# Viewing: decisions

Every decision about this feature, oldest first. Sources: [the architecture file](../../../.agents/ARCHITECTURE.md) and git history.

## D-16: Viewing a photo or video works on web, desktop and Android

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** On all three clients a photo opens and a video plays inside the app. The alternatives and the reason are not recorded.

**Agreed.** The decision settles that a photo or video opens and plays inside the app on all three clients. How it is carried out is still proposed (P-05): the core issues a short-lived signed link to a file, and the platform shows the photo or plays the video from it, straight from S3. Separately, the architecture file's section on the web version on Windows 7 says that if the browser cannot show a photo or video format, the app offers to download the file; that line is not part of D-16.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-21: A JPEG viewing copy for photos a browser cannot show

Status: decided, 2026-12-20

**Before.** The architecture file at e391999 listed this as open question 1: HEIC, RAW and HEVC video would not open and would get no thumbnail in Chrome and Firefox on Windows 7, nor HEIC in the desktop app on Windows. For now the app would show the name and offer a download. A later option was named: a client that can read the format (Android, macOS) adds the thumbnail.

**Decision.** A client that can read a photo format browsers cannot show (HEIC, RAW) uploads a JPEG viewing copy with the photo. The alternatives and the reason are not recorded.

**Agreed.** The decision settles only that a client able to read such a photo also uploads a JPEG copy for viewing, so the photo can be seen on every client. How it is carried out is still proposed (proposed, P-06): the platform decodes the photo and the core encodes the JPEG copy, stored under `.neo/`; Android and macOS can do this for HEIC; the web version cannot, so a photo uploaded from the web is shown by name with an offer to download; HEVC video is not transcoded, plays where the platform can play it and is offered as a download elsewhere.

**Done.** Commit 217fcdc recorded the decision in the architecture file ("Photos a browser cannot show", "Viewing copies", "HEVC video", the bucket layout wording) and added a rule to the Android rules. Nothing is built.

**Changed.** The open question about HEIC, RAW and HEVC was removed from "Open questions" in 217fcdc. Of its parts, only HEVC playback on clients that cannot play it remains there, as a new item; "Open questions" has two other items, not about viewing.

**Outcome.** Nothing yet.
