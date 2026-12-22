//! The network of the desktop app: `reqwest` over rustls with bundled root certificates.

use neo_core::{HttpClient, HttpError, HttpResponse};
use std::time::Duration;

/// How long a connection to the server may take to open.
const CONNECT_TIMEOUT: Duration = Duration::from_secs(10);
/// How long a whole request may take, the answer read included.
const REQUEST_TIMEOUT: Duration = Duration::from_secs(30);

/// Wraps the text of a failed request.
pub(crate) fn to_http_error(message: String) -> HttpError {
    HttpError { message }
}

/// Wraps what the server answered, unchanged.
pub(crate) fn to_http_response(status: u16, body: Vec<u8>) -> HttpResponse {
    HttpResponse { status, body }
}

/// The TLS setup: rustls with the ring provider, trusting only the bundled root certificates.
pub(crate) fn tls_config() -> rustls::ClientConfig {
    // rustls deprecated this function only because the ring provider has no post-quantum key
    // exchange; the ring provider has no other constructor, and the aws-lc one needs a C build.
    #[allow(deprecated)]
    let provider = std::sync::Arc::new(rustls::crypto::ring::default_provider());
    rustls::ClientConfig::builder_with_provider(provider)
        .with_safe_default_protocol_versions()
        .expect("the ring provider supports the default protocol versions")
        .with_root_certificates(root_store())
        .with_no_client_auth()
}

/// The bundled root certificates.
pub(crate) fn root_store() -> rustls::RootCertStore {
    rustls::RootCertStore::from_iter(webpki_roots::TLS_SERVER_ROOTS.iter().cloned())
}

/// The core's network trait over `reqwest`.
pub(crate) struct ReqwestClient {
    client: reqwest::Client,
}

impl ReqwestClient {
    pub(crate) fn new() -> Self {
        Self::with_timeouts(CONNECT_TIMEOUT, REQUEST_TIMEOUT)
    }

    /// Without the timeouts a stalled network never ends the request, and the screen waits for an
    /// answer forever; with them the request fails, which the core reports as a network error.
    fn with_timeouts(connect: Duration, request: Duration) -> Self {
        let client = reqwest::Client::builder()
            .tls_backend_preconfigured(tls_config())
            .connect_timeout(connect)
            .timeout(request)
            .build()
            .expect("the TLS setup is fixed and valid, so the client always builds");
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
    fn the_root_store_holds_roots() {
        assert!(!root_store().is_empty());
    }

    #[test]
    fn the_client_builds_with_the_bundled_roots() {
        let _client = ReqwestClient::new();
    }

    #[test]
    fn the_timeouts_are_ten_and_thirty_seconds() {
        assert_eq!(CONNECT_TIMEOUT, Duration::from_secs(10));
        assert_eq!(REQUEST_TIMEOUT, Duration::from_secs(30));
    }

    #[test]
    fn a_request_that_gets_no_answer_times_out_as_a_network_error() {
        // The system completes the connection into the listener's queue, and nothing ever answers.
        let listener = std::net::TcpListener::bind("127.0.0.1:0").unwrap();
        let url = format!("http://{}", listener.local_addr().unwrap());
        let client =
            ReqwestClient::with_timeouts(Duration::from_millis(200), Duration::from_millis(200));
        let core = neo_core::Core::new(&url, client);
        let runtime = tokio::runtime::Builder::new_current_thread()
            .enable_all()
            .build()
            .unwrap();
        let started = std::time::Instant::now();
        let error = runtime.block_on(core.random_number()).unwrap_err();
        // It failed by waiting out the timeout, not because the connection was refused.
        assert!(started.elapsed() >= Duration::from_millis(200));
        assert_eq!(error.kind, neo_core::CoreErrorKind::Network);
        drop(listener);
    }
}
