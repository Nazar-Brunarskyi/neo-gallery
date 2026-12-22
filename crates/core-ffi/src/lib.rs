//! Thin UniFFI wrapper over `neo-core` for the Android app.
//!
//! No logic lives here: every function forwards to the core. The Kotlin bindings are generated
//! by `just core bindings` into the `com.neogallery.core` package and are never committed.

mod http;

use http::ReqwestClient;

uniffi::setup_scaffolding!();

/// A number from the server.
#[derive(Debug, Clone, PartialEq, Eq, uniffi::Record)]
pub struct RandomNumber {
    pub value: u8,
}

/// What a call of the core failed with: the kind and a short message for the screen.
///
/// Flat: Kotlin gets one exception per kind whose `message` is the core's message, from
/// `Display`. With fields, UniFFI's Kotlin declares a property `message` next to
/// `Throwable.message`, which does not compile.
#[derive(Debug, Clone, PartialEq, Eq, uniffi::Error)]
#[uniffi(flat_error)]
pub enum CoreError {
    Network { message: String },
    Server { message: String },
    BadAnswer { message: String },
}

impl From<neo_core::RandomNumber> for RandomNumber {
    fn from(number: neo_core::RandomNumber) -> Self {
        RandomNumber {
            value: number.value,
        }
    }
}

impl From<neo_core::CoreError> for CoreError {
    fn from(error: neo_core::CoreError) -> Self {
        let message = error.message;
        match error.kind {
            neo_core::CoreErrorKind::Network => CoreError::Network { message },
            neo_core::CoreErrorKind::Server => CoreError::Server { message },
            neo_core::CoreErrorKind::BadAnswer => CoreError::BadAnswer { message },
        }
    }
}

impl std::fmt::Display for CoreError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        let (CoreError::Network { message }
        | CoreError::Server { message }
        | CoreError::BadAnswer { message }) = self;
        f.write_str(message)
    }
}

impl std::error::Error for CoreError {}

/// The core for Android, built from the server's address.
#[derive(uniffi::Object)]
pub struct NeoCore {
    core: neo_core::Core<ReqwestClient>,
}

#[uniffi::export(async_runtime = "tokio")]
impl NeoCore {
    #[uniffi::constructor]
    pub fn new(server_url: String) -> Self {
        NeoCore {
            core: neo_core::Core::new(&server_url, ReqwestClient::new()),
        }
    }

    /// Asks the server for a number.
    pub async fn random_number(&self) -> Result<RandomNumber, CoreError> {
        Ok(self.core.random_number().await?.into())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use neo_core::{CoreErrorKind, RandomNumber as CoreNumber};

    fn core_error(kind: CoreErrorKind) -> neo_core::CoreError {
        neo_core::CoreError {
            kind,
            message: "text".to_string(),
        }
    }

    #[test]
    fn a_network_error_keeps_its_kind_and_message() {
        let error = CoreError::from(core_error(CoreErrorKind::Network));
        assert_eq!(
            error,
            CoreError::Network {
                message: "text".to_string()
            }
        );
    }

    #[test]
    fn a_server_error_keeps_its_kind_and_message() {
        let error = CoreError::from(core_error(CoreErrorKind::Server));
        assert_eq!(
            error,
            CoreError::Server {
                message: "text".to_string()
            }
        );
    }

    #[test]
    fn a_bad_answer_keeps_its_kind_and_message() {
        let error = CoreError::from(core_error(CoreErrorKind::BadAnswer));
        assert_eq!(
            error,
            CoreError::BadAnswer {
                message: "text".to_string()
            }
        );
    }

    #[test]
    fn an_error_shows_as_its_message_alone() {
        // Kotlin's exception message is this text: the error is flat.
        let error = CoreError::from(core_error(CoreErrorKind::Server));
        assert_eq!(error.to_string(), "text");
    }

    #[test]
    fn the_number_keeps_its_value() {
        assert_eq!(RandomNumber::from(CoreNumber { value: 42 }).value, 42);
    }
}
