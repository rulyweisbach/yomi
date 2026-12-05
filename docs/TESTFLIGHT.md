# Getting Yomi onto the family's iPhones (TestFlight)

Everything in the repo is ready: app icon, bundle id `com.tamarbarshavit.yomi`, version `0.1.0 (1)`,
and `ITSAppUsesNonExemptEncryption = NO` (so you won't be asked the export-compliance question
on every upload). The only things that must happen on your Mac / Apple account are below.

## One-time setup (~20 minutes, mostly waiting)

### 1. Sign into Xcode and pick your team
1. Xcode → **Settings → Accounts** → `+` → sign in with your Apple developer Apple ID.
2. Open `ios/Yomi.xcodeproj`, select the **Yomi** target → **Signing & Capabilities**.
3. Tick **Automatically manage signing** and choose your **Team**.
   Xcode creates the signing certificate and registers the bundle id automatically.

> Already done on this Mac: the team (`R22VX6YPZD`) is committed in the project, so Xcode
> should show signing as ready. If you ever clone on a new machine, you only need step 1
> (Accounts sign-in) — the team selection is already saved.

### 2. Create the app record in App Store Connect
1. Go to [App Store Connect](https://appstoreconnect.apple.com) → **My Apps** → `+` → **New App**.
2. Platform **iOS**, Name **יומי** (or "Yomi"), Primary language **Hebrew**,
   Bundle ID **com.tamarbarshavit.yomi**, SKU anything (e.g. `yomi-001`).

### 3. Archive and upload
1. In Xcode, set the run destination to **Any iOS Device (arm64)** (not a simulator).
2. **Product → Archive**. When the Organizer opens: **Distribute App → TestFlight (App Store Connect) → Upload**.
3. Wait ~5–15 minutes for App Store Connect to finish processing the build (you'll get an email).

### 4. Add the family as testers
The simplest path for 3 people is an **internal-style small external group**:

1. App Store Connect → your app → **TestFlight** tab.
2. Under **External Testing** create a group, e.g. "משפחה".
3. Add Tamar, Hila and Noam by the **Apple ID email each one uses on their iPhone**.
   (Kids' Apple IDs in Family Sharing work fine as tester emails.)
4. Attach the build to the group. The **first** build needs a short Beta App Review
   (usually < 24h for a simple app; fill "What to Test" with one Hebrew sentence).
5. Each person gets an email/notification → installs the **TestFlight** app from the App Store →
   taps the invite → installs יומי.

> Alternative with zero review: add them as **Internal Testers**, but that requires inviting
> them as users of your App Store Connect account — fine for Tamar, awkward for the kids.
> The external-group review is one-time per version string, so it's usually the better path.

## Shipping an update later (~5 minutes of your time)

1. Bump the build number (and version only if you want a new version string):
   - Same version, new build (`0.1.0 (2)`): **no review** — testers get it immediately.
   - New version string (`0.2.0 (1)`): one-time beta review again, then it flows.
   In Xcode: target → General → **Build** field, or edit `CURRENT_PROJECT_VERSION` in the pbxproj.
2. **Product → Archive → Distribute App** again.
3. TestFlight auto-notifies all testers; they tap **Update**. Local SwiftData is preserved
   across TestFlight updates, so nobody loses their points or tasks.

## Current limitation to remember

v0.1 keeps all data **on each device**. Tamar's phone can't yet see what Hila and Noam
completed — each phone is its own family. The sync API (in progress) removes this; until then,
for the pilot either use one shared device, or let kids self-report and the parent approve
on the child's device.
