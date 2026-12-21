//! Passes the server's address into the crate and builds the Tauri context.

fn main() {
    // The address is read when the crate is compiled (P-27), so it never passes through the UI.
    println!("cargo:rerun-if-env-changed=NEO_SERVER_URL");
    let server_url = std::env::var("NEO_SERVER_URL")
        .ok()
        .filter(|value| !value.is_empty())
        .unwrap_or_else(|| "http://127.0.0.1:8787".to_string());
    println!("cargo:rustc-env=NEO_SERVER_URL={server_url}");
    tauri_build::build();
}
