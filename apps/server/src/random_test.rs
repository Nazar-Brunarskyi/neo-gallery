use super::{os_number, router, router_with};
use crate::testing::call;
use axum::http::{Method, StatusCode};
use neo_api::{RANDOM_MAX, RANDOM_MIN, RandomNumber};
use std::sync::Arc;

#[tokio::test]
async fn random_answers_200_json() {
    let (status, headers, body) = call(router(), Method::GET, "/random").await;
    assert_eq!(status, StatusCode::OK);
    assert!(
        headers["content-type"]
            .to_str()
            .unwrap()
            .starts_with("application/json")
    );
    let number: RandomNumber = serde_json::from_str(&body).unwrap();
    assert!((RANDOM_MIN..=RANDOM_MAX).contains(&number.value));
}

#[tokio::test]
async fn random_allows_any_origin() {
    let (_, headers, _) = call(router(), Method::GET, "/random").await;
    assert_eq!(headers["access-control-allow-origin"], "*");
}

#[tokio::test]
async fn random_gives_the_lowest_number() {
    let (_, _, body) = call(router_with(Arc::new(|| 1)), Method::GET, "/random").await;
    assert_eq!(body, r#"{"value":1}"#);
}

#[tokio::test]
async fn random_gives_the_highest_number() {
    let (_, _, body) = call(router_with(Arc::new(|| 100)), Method::GET, "/random").await;
    assert_eq!(body, r#"{"value":100}"#);
}

#[test]
fn os_number_stays_in_range() {
    for _ in 0..10_000 {
        let value = os_number();
        assert!((RANDOM_MIN..=RANDOM_MAX).contains(&value));
    }
}

#[tokio::test]
async fn post_to_random_is_not_allowed() {
    let (status, _, _) = call(router(), Method::POST, "/random").await;
    assert_eq!(status, StatusCode::METHOD_NOT_ALLOWED);
}
