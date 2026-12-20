# Android sync

Status: planned

Nothing is built yet; this describes the behaviour as designed. On Android, a new photo on the
phone uploads by itself, like Google Photos, into a folder that belongs to that phone.

## How it works

1. Android notices a new photo (Android owns this, per "What stays on each platform") and hands it to the core (the hand-off is proposed, P-05).
2. The core compares local files with the bucket, queues the upload and retries on failure (proposed, P-05).
3. The phone has its own folder in the storage, named after the phone model or a name the user gives. The phone's folder structure is mirrored inside it.

## Rules and edge cases

- Sync is one-way, phone to storage. Deleting a photo on the phone does not delete it from the storage: the storage acts as a backup.
- For a direct storage, background sync always works. For an account storage it works while the sign-in session is alive (proposed).

See [What the app does](../../../.agents/ARCHITECTURE.md#what-the-app-does) and [Storages](../../../.agents/ARCHITECTURE.md#storages) in the architecture file.

## Where it runs

- Android only. Invariants: I-2 (a direct storage needs no account). See [the invariants](../../../.agents/ARCHITECTURE.md#invariants).

## Decisions

Recorded in [decisions.md](decisions.md): D-26.
