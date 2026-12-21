//! `GET /health`: the server's name and version, to check that it runs and which version is deployed.

use axum::Router;
use axum::http::header::CONTENT_TYPE;
use axum::routing::get;

/// The routes of this feature.
pub fn router() -> Router {
    Router::new().route("/health", get(health))
}

async fn health() -> ([(axum::http::HeaderName, &'static str); 1], String) {
    (
        [(CONTENT_TYPE, "text/plain; charset=utf-8")],
        format!("neo-server {}\n", env!("CARGO_PKG_VERSION")),
    )
}

#[cfg(test)]
#[path = "health_test.rs"]
mod tests;
