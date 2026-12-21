use super::app;
use crate::testing::call;
use axum::http::{Method, StatusCode};

#[tokio::test]
async fn unknown_path_answers_404() {
    let (status, _, _) = call(app(), Method::GET, "/nope").await;
    assert_eq!(status, StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn health_is_routed() {
    let (status, _, _) = call(app(), Method::GET, "/health").await;
    assert_eq!(status, StatusCode::OK);
}
