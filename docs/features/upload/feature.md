# Upload

Status: planned

Nothing is built yet; this describes the behaviour as designed. The user sends photos and videos of
various types to a storage, and on desktop and the web a whole folder with its subfolders.

## How it works

1. The user picks files, or a folder. Desktop uses the folder picker and drag and drop; the web version uses a folder input or drag and drop. A picked file reaches the core by its path on desktop, and as a browser `File` read in parts on the web; the screens pass it on without looking inside (D-52).
2. Each file goes straight to the bucket. Proposed, P-05: the core does the upload, and large files go in parts and can resume after an interruption.
3. The client that uploads a file also creates its thumbnail (D-17; see [thumbnails](../thumbnails/feature.md)).

## Rules and edge cases

- Desktop and web have no automatic sync. Automatic upload is Android only (see [android-sync](../android-sync/feature.md)).
- On the web, two or three files upload at a time, only while the tab is open. After the folder is chosen again, files already uploaded are skipped.

See [The web version on Windows 7](../../../.agents/ARCHITECTURE.md#the-web-version-on-windows-7) and [The core](../../../.agents/ARCHITECTURE.md#the-core-cratescore-proposed).

## Where it runs

- Desktop, Android and web. Invariants: I-1, I-3, I-6. See [the invariants](../../../.agents/ARCHITECTURE.md#invariants).

## Decisions

No decisions recorded yet in [decisions.md](decisions.md).
