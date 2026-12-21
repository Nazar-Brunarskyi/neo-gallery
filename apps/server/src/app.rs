//! The router of the account server.

use crate::{health, random};
use axum::Router;
use axum::http::HeaderValue;
use axum::http::header::ACCESS_CONTROL_ALLOW_ORIGIN;
use axum::middleware::map_response;
use axum::response::Response;

/// Builds the router. The same router runs on Lambda and as a local program.
pub fn app() -> Router {
    Router::new()
        .merge(health::router())
        .merge(random::router())
        .layer(map_response(allow_any_origin))
}

/// Sets `Access-Control-Allow-Origin: *` on every response of the router, including the 404 and
/// 405 that axum answers itself: without it a browser hides the status and reads any error as a
/// network error. A recorded exception (D-59, P-27).
async fn allow_any_origin(mut response: Response) -> Response {
    response
        .headers_mut()
        .insert(ACCESS_CONTROL_ALLOW_ORIGIN, HeaderValue::from_static("*"));
    response
}

#[cfg(test)]
#[path = "app_test.rs"]
mod tests;
