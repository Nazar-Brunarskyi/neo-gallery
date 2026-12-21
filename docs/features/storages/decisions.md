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

## D-33: A storage bucket is created by hand, and the repository holds the permission files and a guide

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 described a "Storage stack, deployed once per storage, in any AWS account. `[proposed]`" (P-03), holding the S3 bucket for the files, a CORS configuration that lets the web version reach the bucket directly, a role for temporary access through which the server issues one-hour keys, and a limited policy for direct connection, so that long-lived keys can see that bucket only. "For personal use both stacks live in one account."

**Decision.** The owner decided on 2026-12-21 that a storage bucket is created by hand. The repository holds the permission files to copy and a setup guide, and the guide is written together with the owner, from the owner's screenshots. The alternative was the storage stack of P-03, deployed by the CDK app once per storage. The owner's reason is not recorded.

**Agreed.** The owner chose the bucket by hand, the permission files, and the guide written with the owner. What follows from that is that there is no storage stack in the CDK app; it has one stack, the service. The rest is the author's sketch, which stage 2's own spec settles. The work is stage 2, with a spec of its own, and needs the key-issuing role of the account feature and a session with the owner. As the spec sketches it, `infrastructure/aws/storage/` holds `bucket-policy.json`, which lets the server's key-issuing role into this bucket and nothing else; `cors.json`, which lets the web version reach the bucket; a policy for the long-lived keys of a direct connection, limited to this bucket; and `README.md`, the guide, step by step with screenshots. A storage may sit in another AWS account than the service.

**Done.** Nothing yet.

**Changed.** 2026-12-21: the CDK app now has two stacks, neo-<stage>-infra and neo-<stage>-server (D-49); there is still no storage stack.

**Outcome.** Nothing yet.

## D-34: Everything is built for AWS S3 first; Cloudflare R2 through an account comes after

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said: "Temporary keys are issued by AWS STS, so the account connection works with AWS S3. A direct connection works with any S3-compatible storage. `[proposed]`" Nothing named Cloudflare R2.

**Decision.** The owner decided on 2026-12-21 that everything is built for AWS S3 first, and that Cloudflare R2 through an account comes after S3 is complete. The alternatives and the reason are not recorded.

**Agreed.** The owner chose the order: S3 first, R2 through an account after. R2 keeps working through a direct connection, as any S3-compatible storage does. R2 through an account needs a second way to issue one-hour keys, Cloudflare's API instead of AWS STS. The author's note, which the owner may overturn and which has no id of its own: the key issuer in the server is written behind one interface, where a second one can be added later. The architecture file lists R2 through an account under "Deferred".

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.
