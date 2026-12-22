---
paths:
  - "apps/server/**"
  - "crates/api/**"
---

# Account server

One Rust backend on AWS Lambda. It signs a user in, remembers which storages belong to an account,
and issues one-hour keys. Nothing else, with one stated exception: `GET /random`, a number from 1 to 100
that the app skeletons ask for. It is scaffolding like `/health` and goes when the first real feature
replaces it. (D-59)

- **Files never pass through the server.** `[review]` No upload, download, listing or thumbnail endpoint. (I-1)
- **No long-lived secret leaves the server.** `[review]` Clients receive temporary keys only. (I-12)
- **One code base, two ways to run.** `[check: just server dev]` The same code runs on Lambda and as a plain local program.
- **Packaged as a zip with `cargo lambda`.** `[check: just server build]` Not as a container. (D-10)
- **Request and response types live in `neo-api`.** `[check: the compiler]` The core compiles
  against them, so a change there is a change to the core. (I-7)
- **The server's own secrets live in the secret `neo-<stage>-server`.** `[review]` Its name reaches
  the Lambda as `NEO_SERVER_SECRET`; a value never goes into code, a Lambda environment variable,
  `.env` or git. (P-31)
- **The server's AWS rights are defined in `infrastructure/aws`.** `[review]` If you need a new one, change
  it there under the infra rules; do not work around it in code.
- **Tests sit beside the code they test, in their own file.** `[review]` In `apps/server`, a file `<name>.rs` is
  tested by `<name>_test.rs` in the same folder, declared at the end of `<name>.rs` as
  `#[cfg(test)] #[path = "<name>_test.rs"] mod tests;`, so the tests see private items. For example,
  `health.rs` is tested by `health_test.rs`. No inline `mod tests { }` block and no `tests/` folder.
  Helpers that several test files share are in `src/testing.rs`. (D-50, P-23)
- **A feature is a module of its own.** `[review]` In `apps/server`, one file, `src/<name>.rs`, until it has a second
  file of code (its test files do not count); then a folder `src/<name>/` whose `mod.rs` holds only
  module declarations and `pub fn router()`, with the tests of its routes in `router_test.rs`,
  declared in `mod.rs` as `#[cfg(test)] #[path = "router_test.rs"] mod tests;`. `app.rs` only joins
  the features' routers. (D-50, P-23)

- **`Access-Control-Allow-Origin: *` is set on every response of the router.** `[check: just server test]`
  A layer in `app.rs` does it, so a 404 or 405 that axum answers itself carries it too; without it a
  browser hides the status and reads any error as "could not be reached". The server holds no
  cookies and takes no credentials, which is why `*` is safe; it is the recorded exception of D-59 and
  P-27. An error that AWS Lambda answers itself, such as a 502, never reaches the router, so it has no
  header and still reads as a network error in a browser.

## Done means

`just server lint` and `just server test` pass, and `just server build` still produces the package.
