//! What a call of the core can fail with.

use serde::Serialize;

/// Which way a call failed. The same on every client.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize)]
#[serde(rename_all = "kebab-case")]
#[cfg_attr(feature = "ts", derive(ts_rs::TS))]
#[cfg_attr(feature = "ts", ts(export, rename_all = "kebab-case"))]
pub enum CoreErrorKind {
    /// The request got no answer.
    Network,
    /// The server answered with an error status.
    Server,
    /// The answer was not what the core expects.
    BadAnswer,
}

/// The error of a call: its kind and a short English message for the screen.
#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[cfg_attr(feature = "ts", derive(ts_rs::TS))]
#[cfg_attr(feature = "ts", ts(export))]
pub struct CoreError {
    pub kind: CoreErrorKind,
    pub message: String,
}

impl CoreError {
    pub(crate) fn network() -> Self {
        CoreError {
            kind: CoreErrorKind::Network,
            message: "The server could not be reached.".to_string(),
        }
    }

    pub(crate) fn server(status: u16) -> Self {
        CoreError {
            kind: CoreErrorKind::Server,
            message: format!("The server answered with an error ({status})."),
        }
    }

    pub(crate) fn bad_answer() -> Self {
        CoreError {
            kind: CoreErrorKind::BadAnswer,
            message: "The server's answer was not understood.".to_string(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn bad_answer_serializes_in_kebab_case() {
        let error = CoreError {
            kind: CoreErrorKind::BadAnswer,
            message: "x".to_string(),
        };
        let json = serde_json::to_string(&error).unwrap();
        assert!(json.contains(r#""kind":"bad-answer""#), "{json}");
    }
}
