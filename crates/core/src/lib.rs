//! Shared logic of NeO Gallery.
//!
//! This crate knows nothing about Tauri, Android, UniFFI or the browser.
//! Anything platform-specific (network, files, key storage, local state)
//! reaches it through traits implemented by the platform.
//!
//! It must always build for `wasm32-unknown-unknown`: run `just core check-wasm`.
