// Yomi sync API — one Lambda behind an HTTP API.
//
// Model: each family's data is a set of opaque records {uuid, entity, updatedAt,
// deleted, payload}. Clients push everything they have; the server merges with
// last-writer-wins per record (tombstones always win) and returns the full
// merged set. Family data is small (tens of records), so full-set sync keeps
// both sides trivial and idempotent — right-sized for the family pilot.
//
// Auth: bearer device tokens created at family-create / join time. Any family
// member can read and write the whole family (pilot scope; per-role rules and
// Cognito come with the extended pilot).

import { DynamoDBClient } from "@aws-sdk/client-dynamodb";
import {
  DynamoDBDocumentClient, GetCommand, PutCommand, QueryCommand, BatchWriteCommand,
} from "@aws-sdk/lib-dynamodb";
import { randomBytes } from "node:crypto";

const db = DynamoDBDocumentClient.from(new DynamoDBClient({}), {
  marshallOptions: { removeUndefinedValues: true },
});
const TABLE = process.env.TABLE ?? "yomi-main";

const MAX_RECORDS_PER_PUSH = 1000;
const MAX_PAYLOAD_CHARS = 100_000;
const UUID_RE = /^[A-Za-z0-9-]{1,64}$/;
const ENTITY_RE = /^[a-z]{1,32}$/;
const ISO_RE = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?Z$/;

const json = (statusCode, body) => ({
  statusCode,
  headers: { "content-type": "application/json" },
  body: JSON.stringify(body),
});

// Unambiguous invite alphabet (no 0/O/1/I/L)
const ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
const inviteCode = () =>
  Array.from(randomBytes(6), (b) => ALPHABET[b % ALPHABET.length]).join("");
const hexToken = (bytes) => randomBytes(bytes).toString("hex");

export const handler = async (event) => {
  const method = event.requestContext?.http?.method ?? "";
  const path = event.rawPath ?? "";
  const route = `${method} ${path}`;

  let body = {};
  if (event.body) {
    try {
      body = JSON.parse(event.isBase64Encoded
        ? Buffer.from(event.body, "base64").toString("utf8")
        : event.body);
    } catch {
      return json(400, { error: "invalid json" });
    }
  }

  try {
    if (route === "POST /families") return await createFamily(body);
    if (route === "POST /join") return await joinFamily(body);

    // Everything below requires a device token
    const auth = event.headers?.authorization ?? "";
    const token = auth.replace(/^Bearer\s+/i, "").trim();
    const tokenItem = token && UUID_RE.test(token)
      ? (await db.send(new GetCommand({
          TableName: TABLE, Key: { PK: `TOKEN#${token}`, SK: "TOKEN" },
        }))).Item
      : null;
    if (!tokenItem) return json(401, { error: "unauthorized" });

    if (route === "POST /sync") return await sync(tokenItem.familyId, body);
    if (route === "GET /family") return await familyInfo(tokenItem.familyId);
    return json(404, { error: "not found" });
  } catch (err) {
    console.error(err);
    return json(500, { error: "server error" });
  }
};

async function createFamily(body) {
  const familyName = typeof body.familyName === "string"
    ? body.familyName.slice(0, 100) : "המשפחה שלנו";
  const familyId = hexToken(6);
  const token = hexToken(24);
  const code = inviteCode();
  const now = new Date().toISOString();

  await db.send(new PutCommand({
    TableName: TABLE,
    Item: { PK: `FAMILY#${familyId}`, SK: "META", familyName, inviteCode: code, createdAt: now },
  }));
  await db.send(new PutCommand({
    TableName: TABLE,
    Item: { PK: `INVITE#${code}`, SK: "INVITE", familyId, createdAt: now },
  }));
  await db.send(new PutCommand({
    TableName: TABLE,
    Item: { PK: `TOKEN#${token}`, SK: "TOKEN", familyId, role: "parent", createdAt: now },
  }));
  return json(200, { familyId, token, inviteCode: code, familyName });
}

async function joinFamily(body) {
  const code = typeof body.inviteCode === "string"
    ? body.inviteCode.toUpperCase().trim() : "";
  if (!/^[A-Z2-9]{6}$/.test(code)) return json(400, { error: "invalid invite code" });

  const invite = (await db.send(new GetCommand({
    TableName: TABLE, Key: { PK: `INVITE#${code}`, SK: "INVITE" },
  }))).Item;
  if (!invite) return json(404, { error: "invite not found" });

  const meta = (await db.send(new GetCommand({
    TableName: TABLE, Key: { PK: `FAMILY#${invite.familyId}`, SK: "META" },
  }))).Item;

  const role = body.role === "parent" ? "parent" : "child";
  const token = hexToken(24);
  await db.send(new PutCommand({
    TableName: TABLE,
    Item: {
      PK: `TOKEN#${token}`, SK: "TOKEN", familyId: invite.familyId, role,
      memberName: typeof body.memberName === "string" ? body.memberName.slice(0, 50) : undefined,
      createdAt: new Date().toISOString(),
    },
  }));
  return json(200, {
    familyId: invite.familyId, token, familyName: meta?.familyName ?? "",
  });
}

async function familyInfo(familyId) {
  const meta = (await db.send(new GetCommand({
    TableName: TABLE, Key: { PK: `FAMILY#${familyId}`, SK: "META" },
  }))).Item;
  if (!meta) return json(404, { error: "family not found" });
  return json(200, { familyId, familyName: meta.familyName, inviteCode: meta.inviteCode });
}

async function sync(familyId, body) {
  const incoming = Array.isArray(body.records) ? body.records : [];
  if (incoming.length > MAX_RECORDS_PER_PUSH) {
    return json(400, { error: "too many records" });
  }

  // Load current server state for the family
  const existing = new Map();
  let lastKey;
  do {
    const page = await db.send(new QueryCommand({
      TableName: TABLE,
      KeyConditionExpression: "PK = :pk AND begins_with(SK, :rec)",
      ExpressionAttributeValues: { ":pk": `FAMILY#${familyId}`, ":rec": "REC#" },
      ExclusiveStartKey: lastKey,
    }));
    for (const item of page.Items ?? []) existing.set(item.uuid, item);
    lastKey = page.LastEvaluatedKey;
  } while (lastKey);

  // Merge: tombstone wins, otherwise newer updatedAt wins
  const writes = [];
  for (const r of incoming) {
    if (!r || !UUID_RE.test(r.uuid ?? "") || !ENTITY_RE.test(r.entity ?? "")
        || !ISO_RE.test(r.updatedAt ?? "")) continue;
    const payload = typeof r.payload === "string" ? r.payload : "{}";
    if (payload.length > MAX_PAYLOAD_CHARS) continue;
    const deleted = r.deleted === true;

    const current = existing.get(r.uuid);
    const currentDeleted = current?.deleted === true;
    const accept =
      !current ||
      (deleted && !currentDeleted) ||
      (deleted === currentDeleted && r.updatedAt > current.updatedAt);
    if (!currentDeleted && accept) {
      const item = {
        PK: `FAMILY#${familyId}`, SK: `REC#${r.uuid}`,
        uuid: r.uuid, entity: r.entity, updatedAt: r.updatedAt,
        deleted, payload: deleted ? "{}" : payload,
      };
      existing.set(r.uuid, item);
      writes.push(item);
    }
  }

  for (let i = 0; i < writes.length; i += 25) {
    await db.send(new BatchWriteCommand({
      RequestItems: {
        [TABLE]: writes.slice(i, i + 25).map((item) => ({ PutRequest: { Item: item } })),
      },
    }));
  }

  return json(200, {
    records: [...existing.values()].map(({ uuid, entity, updatedAt, deleted, payload }) =>
      ({ uuid, entity, updatedAt, deleted, payload })),
  });
}
