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

#[tokio::test]
async fn random_allows_any_origin() {
    let (_, headers, _) = call(app(), Method::GET, "/random").await;
    assert_eq!(headers["access-control-allow-origin"], "*");
}

#[tokio::test]
async fn unknown_path_allows_any_origin() {
    let (status, headers, _) = call(app(), Method::GET, "/nope").await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(headers["access-control-allow-origin"], "*");
}

#[tokio::test]
async fn wrong_method_allows_any_origin() {
    let (status, headers, _) = call(app(), Method::POST, "/random").await;
    assert_eq!(status, StatusCode::METHOD_NOT_ALLOWED);
    assert_eq!(headers["access-control-allow-origin"], "*");
}
