use crate::app::{App, Beat};
use axum::extract::State;
use axum::http::StatusCode;
use axum::routing::post;
use axum::{Json, Router};
use std::sync::Arc;

/// Heartbeat endpoint for lua/heartbeat.lua. JSON body forces a CORS preflight,
/// so web pages can't post here.
pub fn router(app: Arc<App>) -> Router {
    Router::new().route("/hb", post(heartbeat)).with_state(app)
}

async fn heartbeat(State(app): State<Arc<App>>, Json(b): Json<Beat>) -> StatusCode {
    if app.beat(b) {
        StatusCode::OK
    } else {
        StatusCode::NOT_FOUND
    }
}
