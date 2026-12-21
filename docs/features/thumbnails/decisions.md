# Thumbnails: decisions

Every decision about this feature, oldest first. Sources: [the architecture file](../../../.agents/ARCHITECTURE.md) and git history.

## D-17: The client that uploads a file creates its thumbnail

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The client that uploads a file creates its thumbnail, on every client including the web: Android, Windows desktop, macOS desktop, and the web version through the core in WebAssembly. The alternatives and the reason are not recorded.

**Agreed.** Thumbnails are small images shown in a file list. The details are proposal P-06. Related context, not part of what was agreed: the architecture file lists thumbnail speed on the Windows 7 machine under "Deferred".

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-06: Thumbnail and viewing-copy details

Status: proposed, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The core makes photo thumbnails with the same code on every client; the platform supplies one frame of a video and the core turns it into a thumbnail; thumbnails live under `.neo/` in the same bucket. Proposed, not confirmed by the owner. The alternatives and the reason are not recorded.

**Agreed.** A file with no thumbnail is shown by name. On the web, thumbnails are made one at a time, in the background, after the file has uploaded. If the platform cannot decode a video, there is no thumbnail.

**Done.** Nothing yet.

**Changed.** On 2026-12-20 commit 217fcdc widened the row to "Thumbnail and viewing-copy details", adding platform decoding for HEIC (see D-21). The row read "Thumbnail details: core for photos, platform frame for videos, stored under `.neo/`" at e391999.

2026-12-21: on the web, thumbnails are made in a Web Worker (D-54); commit 063f84e changed the architecture file and `feature.md` to say so.

**Outcome.** Nothing yet.
