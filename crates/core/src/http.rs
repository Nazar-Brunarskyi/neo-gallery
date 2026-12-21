//! The network, as the platform gives it to the core.

/// What the server answered: the status and the body, whatever the status is.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HttpResponse {
    pub status: u16,
    pub body: Vec<u8>,
}

/// The request did not get an answer at all.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HttpError {
    pub message: String,
}

/// An HTTP `GET`, implemented by each platform with its own client.
///
/// There is no `Send` bound: the browser wrapper runs on one thread.
#[allow(async_fn_in_trait)]
pub trait HttpClient {
    /// Returns the answer of any status, or an error when there was none.
    async fn get(&self, url: &str) -> Result<HttpResponse, HttpError>;
}
