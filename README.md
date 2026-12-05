# Yomi · יומי

**"היום שלי, בשליטה שלי"** — a Hebrew, right-to-left iOS app that helps kids run their own day (chores, schoolwork, morning/afternoon/evening routines) with Yomi, a soft glowing creature who is always on their side. Parents are the customers; the pilot family is Hila (13) and Noam (10).

Full product spec (Hebrew, v1.1): [docs/spec-v1.1-he.txt](docs/spec-v1.1-he.txt)

## Status

**Phase 1 — home pilot prototype** (spec §16): a fully working native iOS app with local on-device data. No server required yet. The AWS foundation for phase 2 (multi-device sync, AI assistant) is deployed and ready.

## Deviations from the spec (deliberate)

| Spec said | This repo does | Why |
|---|---|---|
| Next.js PWA + Web Push | **Native iOS (SwiftUI + SwiftData)** | Owner decision: start as an iOS app (Apple developer account available). Native local notifications are more reliable than Web Push on iPhone |
| Supabase + Vercel | **AWS** (CloudFormation stack `yomi-foundation`) | Owner already has an AWS account; yomi is kept fully separate from other apps via `yomi-*` naming and `app=yomi` tags |
| Varela Round + Assistant fonts | SF Rounded system font for now | Avoids bundling downloads in v0.1; swap in Google Fonts (OFL) later |

## What's implemented (P1 scope)

**Child side:** home screen with Yomi (glow grows with daily progress), greeting per day part, points balance; day timeline in three blocks (morning/afternoon/evening) + task tray for menu tasks; task card with parent-defined steps checklist, visual timer, "בוצע" celebration; **"ברור לי?"** understanding check on first encounter; **"קשה לי"** with all 8 reasons and tailored help (first-step-only, 5-minute chunking, postpone, parent requests…); rewards world with tiers, saved goal with progress bar, redemption requests, child reward proposals; Yomi chat (canned offline bank, 20 msg/day limit per spec §11.2); profile (content world, Yomi color/style, reminder intensity).

**Parent side:** dashboard with per-child cards, pending redemptions, children's requests, "לא ברור לי" insights; daily approval ("אשר הכול" in one tap, gentle exception marking, auto-approve at 08:00 default); full task management (categories, steps, mandatory/menu, rotation, points); rewards management (prices, limits, frequency caps, approving child proposals); family settings.

**Engine:** points ledger (pending → approved, no penalties ever), daily all-mandatory bonus, sibling rotation duties, local-notification escalation ladder per spec §12.1 (gentle reminder → humorous news flash → special flash; faster in the morning), pre-written Hebrew flash bank so humor works offline.

## Repo layout

```
ios/        SwiftUI app (open ios/Yomi.xcodeproj in Xcode)
infra/      AWS CloudFormation (stack: yomi-foundation)
docs/       Product spec v1.1 (Hebrew)
```

## Running the app

```bash
open ios/Yomi.xcodeproj
```

Select an iPhone simulator and Run. First launch seeds the pilot family (Hila & Noam), the task catalog from spec §9.1, and both kids' reward catalogs from §9.9.

Or from the command line:

```bash
xcodebuild -project ios/Yomi.xcodeproj -scheme Yomi -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

## AWS (phase 2 foundation — deployed)

Stack `yomi-foundation` in `il-central-1`, account shared with other apps but **fully isolated**: all resources named `yomi-*`, tagged `app=yomi`, serverless/on-demand (≈ zero cost at rest).

| Resource | Name | Purpose |
|---|---|---|
| DynamoDB | `yomi-main` | single-table family data (spec §10 model), family-scoped keys |
| S3 | `yomi-photos-<acct>-il-central-1` | target/before/after photos; `evidence/` auto-deletes after 30 days (spec §14) |
| Cognito | `yomi-users` + `yomi-ios` client | parent auth; kids join via family invite |

Redeploy after template changes:

```bash
aws cloudformation deploy --stack-name yomi-foundation --template-file infra/template.yaml --tags app=yomi
```

## Roadmap (next)

1. **Sync API** — API Gateway + Lambda over `yomi-main`, so Hila's and Noam's iPhones and the parents' devices share one family (replaces Supabase Realtime role).
2. **Claude API via backend** — real Yomi chat, step suggestions, "תסדר לי" day arrangement, study plans (spec §11), with the safety rules (distress signals → ער"ן 1201/סה"ר + parent alert).
3. **Photos** — target photos & before/after capture, presigned S3 upload.
4. Timeline drag & drop (15-min grid), exams/homework module (§8.4), family challenges (P2), WhatsApp (P2, 13+ only).

## License / privacy

Personal family project. Minimal data collection (first name, birth year, grade). No ads, no data sharing (spec §14).
