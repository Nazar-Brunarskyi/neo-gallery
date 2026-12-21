# Thumbnails

Status: planned

Nothing is built yet; this describes the behaviour as designed. In a file list the user sees a
small image for each file instead of its name.

## How it works

The creator of the thumbnail is decided (D-17). The steps below follow P-06, which is proposed.

1. The client that uploads a file creates its thumbnail and uploads it next to the file under `.neo/` in the same bucket.
2. Photos: the core scales the photo down to a small JPEG with the same code on every client.
3. Videos: the platform supplies one frame and the core turns it into a thumbnail.
4. On the web, thumbnails are made one at a time, in the background, after the file itself has uploaded. The work runs in a Web Worker; the video frame is taken in the page and handed to it ([D-54](../../decisions/platforms.md)).

## Rules and edge cases

- A file with no thumbnail is shown by name. A video the platform cannot decode gets none.
- Thumbnail speed on the Windows 7 machine is deferred: build as if there is no problem.

See [Thumbnails in detail](../../../.agents/ARCHITECTURE.md#thumbnails-in-detail-proposed) and [Deferred](../../../.agents/ARCHITECTURE.md#deferred).

## Where it runs

- Android, Windows desktop, macOS desktop, and the web version through the core in WebAssembly. Invariants: I-3, I-4, I-6. See [the invariants](../../../.agents/ARCHITECTURE.md#invariants).

## Decisions

Recorded in [decisions.md](decisions.md): D-17, P-06.
