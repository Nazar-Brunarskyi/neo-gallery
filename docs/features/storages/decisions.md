# Storages: decisions

Every decision about this feature, oldest first. Sources: [the architecture file](../../../.agents/ARCHITECTURE.md) and git history.

## D-06: Apps talk to S3 directly, with two ways to connect a storage

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** Apps talk to S3 directly. A storage is connected in one of two ways: a direct connection, where the user enters the bucket and keys, and an account connection, where the user signs in and the account's storages become available. Both can be used on one device at once. The alternatives and the reason are not recorded, except that files never pass through the account server and a direct storage needs no server.

**Agreed.** A direct connection needs no account and no server and keeps long-lived keys in the system's protected key storage. It is available on desktop and Android. An account connection needs the server only to sign in and to issue temporary keys, and is available on desktop, Android and web. Invariants I-1 and I-2 are related to it. A direct connection works with any S3-compatible storage; the account connection works with AWS S3 because the keys come from AWS STS (this sentence is proposed; it has no row id).

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-07: Account keys last one hour and refresh automatically

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** Keys issued through an account last one hour and refresh automatically. Signing out removes the account's storages from the device. The reason is not recorded.

**Agreed.** While the app is open and the user is signed in, the core fetches new keys before the old ones expire (that the core does it is proposed, P-05). On sign-out every storage that came from the account is removed from the device, and direct storages stay. Invariant I-12 is related to it: keys that come from an account are temporary and leave the device on sign-out.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-07: The web version works through an account only

Status: proposed, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The web version works only through an account, and sign-out also clears the local cache of the account's storages. Proposed, not confirmed by the owner. The alternatives are not recorded; the architecture file gives one reason: long-lived keys are never stored in a browser.

**Agreed.** Nothing beyond the proposal itself: it is followed, but not treated as settled. Invariant I-12 is related to it.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.
