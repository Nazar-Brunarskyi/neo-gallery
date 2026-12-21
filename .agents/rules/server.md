---
paths:
  - "apps/server/**"
  - "crates/api/**"
---

# Account server

One Rust backend on AWS Lambda. It signs a user in, remembers which storages belong to an account,
and issues one-hour keys. Nothing else.

- **Files never pass through the server.** `[review]` No upload, download, listing or thumbnail endpoint. (I-1)
- **No long-lived secret leaves the server.** `[review]` Clients receive temporary keys only. (I-12)
- **One code base, two ways to run.** `[check: just server dev]` The same code runs on Lambda and as a plain local program.
- **Packaged as a zip with `cargo lambda`.** `[check: just server build]` Not as a container. (D-10)
- **Request and response types live in `neo-api`.** `[check: the compiler]` The core compiles
  against them, so a change there is a change to the core. (I-7)
- **The server's AWS rights are defined in `infrastructure/aws`.** `[review]` If you need a new one, change
  it there under the infra rules; do not work around it in code.

## Done means

`just server lint` and `just server test` pass, and `just server build` still produces the package.
