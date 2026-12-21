//! Account server of NeO Gallery. Runs on AWS Lambda, and as a plain program locally.
//!
//! Files never pass through it: it only signs users in, remembers which storages
//! belong to an account, and hands out one-hour keys to them.

mod app;
mod health;
mod random;
#[cfg(test)]
mod testing;

#[tokio::main]
async fn main() -> Result<(), lambda_http::Error> {
    if std::env::var_os("AWS_LAMBDA_RUNTIME_API").is_some() {
        return lambda_http::run(app::app()).await;
    }
    let addr = std::env::var("NEO_SERVER_ADDR").unwrap_or_else(|_| "127.0.0.1:8787".to_string());
    let listener = tokio::net::TcpListener::bind(&addr).await?;
    println!("neo-server listening on {addr}");
    axum::serve(listener, app::app()).await?;
    Ok(())
}
