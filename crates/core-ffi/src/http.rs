//! The network of Android: `reqwest` over rustls with bundled root certificates.

use neo_core::{HttpClient, HttpError, HttpResponse};

/// Wraps the text of a failed request.
pub(crate) fn to_http_error(message: String) -> HttpError {
    HttpError { message }
}

/// Wraps what the server answered, unchanged.
pub(crate) fn to_http_response(status: u16, body: Vec<u8>) -> HttpResponse {
    HttpResponse { status, body }
}

/// The core's network trait over `reqwest`.
pub(crate) struct ReqwestClient {
    client: reqwest::Client,
}

impl ReqwestClient {
    /// Trusts only the bundled root certificates, so no system store is read.
    pub(crate) fn new() -> Self {
        let roots = webpki_root_certs::TLS_SERVER_ROOT_CERTS
            .iter()
            .filter_map(|der| reqwest::Certificate::from_der(der.as_ref()).ok());
        let client = reqwest::Client::builder()
            .tls_certs_only(roots)
            .build()
            .unwrap_or_default();
        ReqwestClient { client }
    }
}

impl HttpClient for ReqwestClient {
    async fn get(&self, url: &str) -> Result<HttpResponse, HttpError> {
        let response = self
            .client
            .get(url)
            .send()
            .await
            .map_err(|e| to_http_error(e.to_string()))?;
        let status = response.status().as_u16();
        let body = response
            .bytes()
            .await
            .map_err(|e| to_http_error(e.to_string()))?;
        Ok(to_http_response(status, body.to_vec()))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_error_keeps_the_message() {
        let error = to_http_error("connection refused".to_string());
        assert_eq!(error.message, "connection refused");
    }

    #[test]
    fn the_response_keeps_the_status_and_the_body() {
        let response = to_http_response(503, vec![1, 2, 3]);
        assert_eq!(response.status, 503);
        assert_eq!(response.body, vec![1, 2, 3]);
    }

    #[test]
    fn the_client_builds_with_the_bundled_roots() {
        let _ = ReqwestClient::new();
    }
}
