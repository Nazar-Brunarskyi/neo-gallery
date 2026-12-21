//! The command the screen calls: it forwards to the core and changes nothing.

use crate::http::ReqwestClient;
use neo_core::{Core, CoreError, HttpClient, RandomNumber};
use tauri::State;

/// The core's answer or its error, as it is.
async fn forward<H: HttpClient>(core: &Core<H>) -> Result<RandomNumber, CoreError> {
    core.random_number().await
}

/// Resolves with a `RandomNumber`; rejects with a `CoreError` (what `createTauriPlatform` expects).
#[tauri::command]
pub async fn random_number(
    core: State<'_, Core<ReqwestClient>>,
) -> Result<RandomNumber, CoreError> {
    forward(core.inner()).await
}

#[cfg(test)]
mod tests {
    use super::*;
    use neo_core::{Core, CoreErrorKind, HttpClient, HttpError, HttpResponse, RandomNumber};

    struct Fake {
        answer: Result<HttpResponse, HttpError>,
    }

    impl HttpClient for Fake {
        async fn get(&self, _url: &str) -> Result<HttpResponse, HttpError> {
            self.answer.clone()
        }
    }

    fn ask(answer: Result<HttpResponse, HttpError>) -> Result<RandomNumber, neo_core::CoreError> {
        pollster::block_on(forward(&Core::new("https://x.test", Fake { answer })))
    }

    #[test]
    fn the_number_is_returned() {
        let answer = Ok(HttpResponse {
            status: 200,
            body: br#"{"value":42}"#.to_vec(),
        });
        assert_eq!(ask(answer), Ok(RandomNumber { value: 42 }));
    }

    #[test]
    fn a_network_failure_is_the_core_error_unchanged() {
        let answer = Err(HttpError {
            message: "offline".to_string(),
        });
        let error = ask(answer).unwrap_err();
        assert_eq!(error.kind, CoreErrorKind::Network);
        assert_eq!(error.message, "The server could not be reached.");
    }

    #[test]
    fn a_server_error_is_the_core_error_unchanged() {
        let answer = Ok(HttpResponse {
            status: 503,
            body: Vec::new(),
        });
        let error = ask(answer).unwrap_err();
        assert_eq!(error.kind, CoreErrorKind::Server);
        assert_eq!(error.message, "The server answered with an error (503).");
    }
}
