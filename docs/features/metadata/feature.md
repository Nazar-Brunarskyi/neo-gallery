# Metadata

Status: planned

Nothing is built yet, and this is not part of the first version. Plain folder structure is enough
for now; later the user gets albums, tags and search.

## How it works

1. Albums, tags and search will be stored as files under `.neo/` in the bucket itself.
2. Each client builds a local index from those files.

## Rules and edge cases

- They work with no server and no account, so they work with a direct storage (I-2).
- The format of the metadata files is not decided yet (an open question in the architecture file).

See [Open questions](../../../.agents/ARCHITECTURE.md#open-questions) in the architecture file.

## Where it runs

- D-22 settles that each client builds a local index from the files under `.neo/`. What is still open is the format of those files (open question 1). Invariants: I-2, I-6. See [the invariants](../../../.agents/ARCHITECTURE.md#invariants).

## Decisions

Recorded in [decisions.md](decisions.md): D-18, D-22.
