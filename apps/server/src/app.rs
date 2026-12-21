//! The router of the account server.

use axum::Router;
use axum::http::header::CONTENT_TYPE;
use axum::routing::get;

/// Builds the router. The same router runs on Lambda and as a local program.
pub fn app() -> Router {
    Router::new().route("/health", get(health))
}

async fn health() -> ([(axum::http::HeaderName, &'static str); 1], String) {
    (
        [(CONTENT_TYPE, "text/plain; charset=utf-8")],
        format!("neo-server {}\n", env!("CARGO_PKG_VERSION")),
    )
}

#[cfg(test)]
mod tests {
    use super::app;
    use axum::body::Body;
    use axum::http::{Method, Request, StatusCode};
    use http_body_util::BodyExt;
    use tower::ServiceExt;

    async fn call(method: Method, path: &str) -> (StatusCode, String) {
        let request = Request::builder()
            .method(method)
            .uri(path)
            .body(Body::empty())
            .unwrap();
        let response = app().oneshot(request).await.unwrap();
        let status = response.status();
        let bytes = response.into_body().collect().await.unwrap().to_bytes();
        (status, String::from_utf8(bytes.to_vec()).unwrap())
    }

    #[tokio::test]
    async fn health_answers_200_with_the_version() {
        let (status, body) = call(Method::GET, "/health").await;
        assert_eq!(status, StatusCode::OK);
        assert_eq!(body, format!("neo-server {}\n", env!("CARGO_PKG_VERSION")));
    }

    #[tokio::test]
    async fn health_has_a_text_plain_content_type() {
        let request = Request::builder()
            .uri("/health")
            .body(Body::empty())
            .unwrap();
        let response = app().oneshot(request).await.unwrap();
        let value = response.headers()["content-type"].to_str().unwrap();
        assert!(value.starts_with("text/plain"));
    }

    #[tokio::test]
    async fn unknown_path_answers_404() {
        let (status, _) = call(Method::GET, "/nope").await;
        assert_eq!(status, StatusCode::NOT_FOUND);
    }

    #[tokio::test]
    async fn post_to_health_is_not_allowed() {
        let (status, _) = call(Method::POST, "/health").await;
        assert_eq!(status, StatusCode::METHOD_NOT_ALLOWED);
    }
}
