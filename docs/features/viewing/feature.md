# Viewing

Status: planned

Nothing is built yet; this describes the behaviour as designed. On all three clients a photo opens
and a video plays inside the app.

## How it works

These two steps follow P-05, which is proposed.

1. The core issues a short-lived signed link to the file.
2. The platform shows the photo or plays the video from that link, straight from S3.
3. For a photo a browser cannot show (HEIC, RAW), the client that uploaded it also stored a JPEG viewing copy, and that copy is shown.

## Rules and edge cases

- A client that cannot read such a photo (the web version for HEIC) cannot make the copy: a photo uploaded from there is shown by name with an offer to download (proposed, P-06).
- HEVC video is not transcoded. It plays where the platform can play it and is offered as a download elsewhere (proposed, P-06).
- If the browser cannot show a photo or video format, the app offers to download the file.

See [Thumbnails in detail](../../../.agents/ARCHITECTURE.md#thumbnails-in-detail-proposed) for viewing copies.

## Where it runs

- Web, desktop and Android. Invariants: I-1, I-3. See [the invariants](../../../.agents/ARCHITECTURE.md#invariants).

## Decisions

Recorded in [decisions.md](decisions.md): D-16, D-21.
