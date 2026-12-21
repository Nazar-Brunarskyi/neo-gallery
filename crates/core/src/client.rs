//! The core object: the calls clients make.

use crate::{CoreError, HttpClient, RandomNumber};
use neo_api::{RANDOM_MAX, RANDOM_MIN, RANDOM_PATH};

/// The core, built from the server's address and the platform's network.
pub struct Core<H: HttpClient> {
    server_url: String,
    http: H,
}

impl<H: HttpClient> Core<H> {
    /// `server_url` may end in slashes: they are dropped.
    pub fn new(server_url: &str, http: H) -> Self {
        Core {
            server_url: server_url.trim_end_matches('/').to_string(),
            http,
        }
    }

    /// Asks the server for a number from `RANDOM_MIN` to `RANDOM_MAX`.
    pub async fn random_number(&self) -> Result<RandomNumber, CoreError> {
        let url = format!("{}{}", self.server_url, RANDOM_PATH);
        let response = self
            .http
            .get(&url)
            .await
            .map_err(|_| CoreError::network())?;
        if !(200..300).contains(&response.status) {
            return Err(CoreError::server(response.status));
        }
        let number: RandomNumber =
            serde_json::from_slice(&response.body).map_err(|_| CoreError::bad_answer())?;
        if !(RANDOM_MIN..=RANDOM_MAX).contains(&number.value) {
            return Err(CoreError::bad_answer());
        }
        Ok(number)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{CoreErrorKind, HttpClient, HttpError, HttpResponse, RandomNumber};
    use std::cell::RefCell;

    struct Fake {
        asked: RefCell<Vec<String>>,
        answer: Result<HttpResponse, HttpError>,
    }

    impl Fake {
        fn body(status: u16, body: &str) -> Self {
            Fake {
                asked: RefCell::new(Vec::new()),
                answer: Ok(HttpResponse {
                    status,
                    body: body.as_bytes().to_vec(),
                }),
            }
        }
        fn failing() -> Self {
            Fake {
                asked: RefCell::new(Vec::new()),
                answer: Err(HttpError {
                    message: "offline".to_string(),
                }),
            }
        }
    }

    impl HttpClient for &Fake {
        async fn get(&self, url: &str) -> Result<HttpResponse, HttpError> {
            self.asked.borrow_mut().push(url.to_string());
            self.answer.clone()
        }
    }

    fn ask(fake: &Fake) -> Result<RandomNumber, crate::CoreError> {
        pollster::block_on(Core::new("https://x.test", fake).random_number())
    }

    #[test]
    fn a_good_answer_is_read() {
        let fake = Fake::body(200, r#"{"value":42}"#);
        assert_eq!(ask(&fake), Ok(RandomNumber { value: 42 }));
    }

    #[test]
    fn the_address_with_or_without_a_slash_asks_the_same_url() {
        for server in ["https://x.test/", "https://x.test", "https://x.test//"] {
            let fake = Fake::body(200, r#"{"value":1}"#);
            pollster::block_on(Core::new(server, &fake).random_number()).unwrap();
            assert_eq!(
                *fake.asked.borrow(),
                vec!["https://x.test/random"],
                "{server}"
            );
        }
    }

    #[test]
    fn an_error_status_is_a_server_error() {
        let error = ask(&Fake::body(500, "")).unwrap_err();
        assert_eq!(error.kind, CoreErrorKind::Server);
        assert_eq!(error.message, "The server answered with an error (500).");
    }

    #[test]
    fn an_answer_not_understood_is_a_bad_answer() {
        for body in ["not json", r#"{"value":0}"#, r#"{"value":101}"#] {
            let error = ask(&Fake::body(200, body)).unwrap_err();
            assert_eq!(error.kind, CoreErrorKind::BadAnswer, "{body}");
            assert_eq!(error.message, "The server's answer was not understood.");
        }
    }

    #[test]
    fn a_failed_request_is_a_network_error() {
        let error = ask(&Fake::failing()).unwrap_err();
        assert_eq!(error.kind, CoreErrorKind::Network);
        assert_eq!(error.message, "The server could not be reached.");
    }
}
