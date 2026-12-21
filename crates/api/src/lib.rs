//! Request and response types shared by `neo-core` and `neo-server`.
//!
//! Both sides compile against these types, so they cannot drift apart.

mod random;

pub use random::{RANDOM_MAX, RANDOM_MIN, RANDOM_PATH, RandomNumber};
