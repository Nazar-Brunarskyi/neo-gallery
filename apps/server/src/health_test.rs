use super::router;
use crate::testing::call;
use axum::http::{Method, StatusCode};

#[tokio::test]
async fn health_answers_200_with_the_version() {
    let (status, _, body) = call(router(), Method::GET, "/health").await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(body, format!("neo-server {}\n", env!("CARGO_PKG_VERSION")));
}

#[tokio::test]
async fn health_has_a_text_plain_content_type() {
    let (_, headers, _) = call(router(), Method::GET, "/health").await;
    let value = headers["content-type"].to_str().unwrap();
    assert!(value.starts_with("text/plain"));
}

#[tokio::test]
async fn post_to_health_is_not_allowed() {
    let (status, _, _) = call(router(), Method::POST, "/health").await;
    assert_eq!(status, StatusCode::METHOD_NOT_ALLOWED);
}
