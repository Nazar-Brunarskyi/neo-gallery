//! `GET /random`: a number from 1 to 100.

use std::sync::Arc;

use axum::Json;
use axum::Router;
use axum::extract::State;
use axum::http::HeaderName;
use axum::http::header::ACCESS_CONTROL_ALLOW_ORIGIN;
use axum::routing::get;
use neo_api::{RANDOM_MAX, RANDOM_MIN, RANDOM_PATH, RandomNumber};

type Source = Arc<dyn Fn() -> u8 + Send + Sync>;

/// The routes of this feature.
pub fn router() -> Router {
    router_with(Arc::new(os_number))
}

fn router_with(source: Source) -> Router {
    Router::new()
        .route(RANDOM_PATH, get(random))
        .with_state(source)
}

/// A number drawn uniformly from `RANDOM_MIN..=RANDOM_MAX` by `rand`'s thread generator, a ChaCha generator seeded by the operating system.
fn os_number() -> u8 {
    rand::random_range(RANDOM_MIN..=RANDOM_MAX)
}

async fn random(
    State(source): State<Source>,
) -> ([(HeaderName, &'static str); 1], Json<RandomNumber>) {
    (
        [(ACCESS_CONTROL_ALLOW_ORIGIN, "*")],
        Json(RandomNumber { value: source() }),
    )
}

#[cfg(test)]
#[path = "random_test.rs"]
mod tests;
