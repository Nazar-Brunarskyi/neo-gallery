//! Thin WebAssembly wrapper over `neo-core` for the web version.
//!
//! No logic lives here: every function forwards to the core.

mod http;

use http::FetchClient;
use serde::Serialize;
use wasm_bindgen::prelude::*;

/// Hands a value to JavaScript as plain objects, not `Map` (D-56). A value that cannot be
/// serialized becomes a string that says why, so JavaScript never sees a silent `null`.
fn to_js<T: Serialize>(value: &T) -> Result<JsValue, JsValue> {
    value
        .serialize(&serde_wasm_bindgen::Serializer::json_compatible())
        .map_err(|error| JsValue::from_str(&error.to_string()))
}

/// The core for the browser.
// Same surface for every client: the Tauri command for `randomNumber` arrives with the
// desktop app (Task 14 of the app skeletons plan), and `neo-ffi` with the Android app.
#[wasm_bindgen]
pub struct NeoCore {
    core: neo_core::Core<FetchClient>,
}

#[wasm_bindgen]
impl NeoCore {
    #[wasm_bindgen(constructor)]
    pub fn new(server_url: &str) -> NeoCore {
        NeoCore {
            core: neo_core::Core::new(server_url, FetchClient::default()),
        }
    }

    /// Resolves with a `RandomNumber`; rejects with a `CoreError`.
    #[wasm_bindgen(js_name = randomNumber)]
    pub async fn random_number(&self) -> Result<JsValue, JsValue> {
        match self.core.random_number().await {
            Ok(number) => to_js(&number),
            Err(error) => Err(to_js(&error)?),
        }
    }
}
