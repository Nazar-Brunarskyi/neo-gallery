//! The router of the account server.

use crate::{health, random};
use axum::Router;

/// Builds the router. The same router runs on Lambda and as a local program.
pub fn app() -> Router {
    Router::new()
        .merge(health::router())
        .merge(random::router())
}

#[cfg(test)]
#[path = "app_test.rs"]
mod tests;
