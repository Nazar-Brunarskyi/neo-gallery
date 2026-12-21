# Storages

Status: planned

Nothing is built yet; this describes the behaviour as designed. The user connects an S3 bucket to
the app, either by typing its keys in (a direct connection) or by signing in to an account that has
storages attached (an account connection). Both kinds can be in use on one device at once.

## How it works

1. A direct connection: the user enters the bucket and its keys. Nothing else is needed: no account, no server.
2. An account connection: after sign-in, the account's storages appear on the device with temporary keys that last one hour.
3. While the app is open and the user is signed in, the core fetches new keys before the old ones expire (that the core does it is proposed, P-05).

## Rules and edge cases

- Long-lived keys of a direct connection are kept in the system's protected key storage.
- On sign-out every storage that came from the account is removed from the device; direct storages stay. The local cache of the removed storages is deleted too (proposed).
- The web version has no direct connection: it works only through an account (proposed).
- A direct connection works with any S3-compatible storage; an account connection works with AWS S3, because the keys come from AWS STS (proposed; no row id).

The comparison table is in [Storages](../../../.agents/ARCHITECTURE.md#storages) in the architecture file.

## Where it runs

- Direct connection: desktop and Android. Account connection: desktop, Android and web.
- Invariants: I-2 (a direct storage needs no account and no server), I-12 (long-lived keys never reach a browser). See [the invariants](../../../.agents/ARCHITECTURE.md#invariants).

## Decisions

Recorded in [decisions.md](decisions.md): D-06, D-07, P-07, D-33, D-34.
