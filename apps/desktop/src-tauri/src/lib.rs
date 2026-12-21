//! The desktop shell of NeO Gallery. It only forwards the screen's calls to `neo-core` (I-5).

mod http;
mod random;

use http::ReqwestClient;
use neo_core::Core;

/// The server's address, fixed when the crate is compiled (build.rs, P-27).
const SERVER_URL: &str = env!("NEO_SERVER_URL");

/// Starts the app: one `Core` in Tauri's state, one command.
pub fn run() {
    tauri::Builder::default()
        .manage(Core::new(SERVER_URL, ReqwestClient::new()))
        .invoke_handler(tauri::generate_handler![random::random_number])
        .run(tauri::generate_context!())
        .expect("the desktop app failed to start");
}
