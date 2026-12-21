//! The network of the browser: `reqwest`, which on `wasm32` is the browser's `fetch`.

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
#[derive(Default)]
pub(crate) struct FetchClient {
    client: reqwest::Client,
}

impl HttpClient for FetchClient {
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
        let error = to_http_error("failed to fetch".to_string());
        assert_eq!(error.message, "failed to fetch");
    }

    #[test]
    fn the_response_keeps_the_status_and_the_body() {
        let response = to_http_response(503, vec![1, 2, 3]);
        assert_eq!(response.status, 503);
        assert_eq!(response.body, vec![1, 2, 3]);
    }
}
