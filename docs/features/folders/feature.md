# Folders

Status: planned

Nothing is built yet; this describes the behaviour as designed. The user can create a folder in a
storage, for an event say, and upload into it, or add files to an existing folder.

## How it works

1. The user creates a folder in a storage.
2. The user uploads files into it, or into a folder that already exists.

## Rules and edge cases

- Where folders live in the bucket is defined in the core only, so every client agrees (I-6).
- Plain folder structure is the only metadata for now (see [metadata](../metadata/feature.md)).

See [What the app does](../../../.agents/ARCHITECTURE.md#what-the-app-does) in the architecture file.

## Where it runs

- Every client. Invariants: I-6. See [the invariants](../../../.agents/ARCHITECTURE.md#invariants).

## Decisions

No decisions recorded yet in [decisions.md](decisions.md).
