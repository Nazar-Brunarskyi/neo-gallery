//! The router of the account server.

use crate::health;
use axum::Router;

/// Builds the router. The same router runs on Lambda and as a local program.
pub fn app() -> Router {
    Router::new().merge(health::router())
}

#[cfg(test)]
#[path = "app_test.rs"]
mod tests;
