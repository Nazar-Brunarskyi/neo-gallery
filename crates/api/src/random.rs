//! `GET /random`: the path, the range and the answer.

use serde::{Deserialize, Serialize};

/// The path of the route.
pub const RANDOM_PATH: &str = "/random";
/// The lowest number the server gives.
pub const RANDOM_MIN: u8 = 1;
/// The highest number the server gives.
pub const RANDOM_MAX: u8 = 100;

/// The answer of `GET /random`.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "ts", derive(ts_rs::TS))]
#[cfg_attr(feature = "ts", ts(export))]
pub struct RandomNumber {
    pub value: u8,
}

#[cfg(test)]
#[path = "random_test.rs"]
mod tests;
