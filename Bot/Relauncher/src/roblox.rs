use crate::store::Account;
use reqwest::header::{CONTENT_TYPE, COOKIE, ORIGIN, REFERER};
use serde::Deserialize;
use std::time::{SystemTime, UNIX_EPOCH};

const UA: &str = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36";

#[derive(Deserialize)]
pub struct AuthedUser {
    pub id: u64,
    pub name: String,
    #[serde(rename = "displayName", default)]
    pub display_name: String,
}

/// Why a cookie check failed. `retryable` ones (rate limit, network) are worth
/// another attempt after a pause; the rest are the account's own state.
pub enum AuthError {
    Invalid,            // 401 — cookie expired or wrong
    Moderated(String),  // 403 "User is moderated" — cookie fine, account banned
    RateLimited,        // 429 or request timed out — back off and retry
    Network(String),    // connection error
    Other(String),      // anything else, message included
}

impl AuthError {
    pub fn retryable(&self) -> bool {
        matches!(self, AuthError::RateLimited | AuthError::Network(_))
    }

    pub fn message(&self) -> String {
        match self {
            AuthError::Invalid => "cookie expired or invalid".into(),
            AuthError::Moderated(m) => format!("account banned ({m})"),
            AuthError::RateLimited => "rate limited by Roblox".into(),
            AuthError::Network(m) => format!("network error: {m}"),
            AuthError::Other(m) => m.clone(),
        }
    }
}

fn roblox_error_message(body: &str) -> Option<String> {
    #[derive(Deserialize)]
    struct Err {
        message: Option<String>,
    }
    #[derive(Deserialize)]
    struct Body {
        errors: Vec<Err>,
    }
    serde_json::from_str::<Body>(body)
        .ok()?
        .errors
        .into_iter()
        .find_map(|e| e.message)
        .filter(|m| !m.is_empty())
}

#[derive(Clone)]
pub struct Client {
    http: reqwest::Client,
}

fn cookie(c: &str) -> String {
    format!(".ROBLOSECURITY={}", c.trim())
}

impl Client {
    pub fn new() -> Self {
        let http = reqwest::Client::builder()
            .user_agent(UA)
            .timeout(std::time::Duration::from_secs(20))
            .build()
            .expect("http client");
        Self { http }
    }

    pub async fn authed_user(&self, ck: &str) -> Result<AuthedUser, AuthError> {
        let res = match self
            .http
            .get("https://users.roblox.com/v1/users/authenticated")
            .header(COOKIE, cookie(ck))
            .send()
            .await
        {
            Ok(r) => r,
            Err(e) if e.is_timeout() => return Err(AuthError::RateLimited),
            Err(e) => return Err(AuthError::Network(e.to_string())),
        };
        let status = res.status();
        if status.is_success() {
            return res.json().await.map_err(|e| AuthError::Other(e.to_string()));
        }
        let msg = res.text().await.ok().and_then(|b| roblox_error_message(&b));
        Err(match status.as_u16() {
            401 => AuthError::Invalid,
            429 => AuthError::RateLimited,
            403 if msg.as_deref().is_some_and(|m| m.to_lowercase().contains("moderat")) => {
                AuthError::Moderated(msg.unwrap())
            }
            code => AuthError::Other(msg.unwrap_or_else(|| format!("cookie check failed ({code})"))),
        })
    }

    pub async fn headshot(&self, user_id: u64) -> Option<String> {
        #[derive(Deserialize)]
        struct Item {
            #[serde(rename = "imageUrl")]
            image_url: Option<String>,
        }
        #[derive(Deserialize)]
        struct Res {
            data: Vec<Item>,
        }
        let url = format!(
            "https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds={user_id}&size=48x48&format=Png&isCircular=false"
        );
        let res: Res = self.http.get(url).send().await.ok()?.json().await.ok()?;
        res.data.into_iter().next()?.image_url
    }

    pub async fn auth_ticket(&self, ck: &str) -> Result<String, anyhow::Error> {
        let mut csrf = String::new();
        for _ in 0..3 {
            let mut req = self
                .http
                .post("https://auth.roblox.com/v1/authentication-ticket")
                .header(COOKIE, cookie(ck))
                .header(REFERER, "https://www.roblox.com/")
                .header(ORIGIN, "https://www.roblox.com")
                .header(CONTENT_TYPE, "application/json")
                .body("{}");
            if !csrf.is_empty() {
                req = req.header("x-csrf-token", &csrf);
            }
            let res = req.send().await?;
            let h = res.headers();
            if let Some(t) = h.get("rbx-authentication-ticket").and_then(|v| v.to_str().ok()) {
                return Ok(t.to_string());
            }
            if let Some(kind) = h.get("rblx-challenge-type").and_then(|v| v.to_str().ok()) {
                return Err(anyhow::anyhow!("Roblox requested verification ({kind})"));
            }
            let status = res.status();
            if status.as_u16() == 403 {
                if let Some(tok) = h.get("x-csrf-token").and_then(|v| v.to_str().ok()) {
                    csrf = tok.to_string();
                    continue;
                }
            }
            if status.as_u16() == 401 {
                return Err(anyhow::anyhow!("cookie invalid or expired"));
            }
            return Err(anyhow::anyhow!("auth ticket failed ({status})"));
        }
        Err(anyhow::anyhow!("auth ticket: csrf loop"))
    }
}

pub fn launch_uri(ticket: &str, a: &Account) -> String {
    let now = SystemTime::now().duration_since(UNIX_EPOCH).unwrap_or_default();
    let tracker = 100_000_000_000u64 + (now.as_nanos() as u64 % 900_000_000_000);
    let place = a.place_id;
    let base = "https://www.roblox.com/Game/PlaceLauncher.ashx";
    let launcher = match (non_empty(&a.link_code), non_empty(&a.job_id)) {        (Some(code), _) => format!(
            "{base}?request=RequestPrivateGame&browserTrackerId={tracker}&placeId={place}&linkCode={code}&isPlayTogetherGame=false"
        ),
        (None, Some(job)) => format!(
            "{base}?request=RequestGameJob&browserTrackerId={tracker}&placeId={place}&gameId={job}&isPlayTogetherGame=false"
        ),
        _ => format!(
            "{base}?request=RequestGame&browserTrackerId={tracker}&placeId={place}&isPlayTogetherGame=false"
        ),
    };
    format!(
        "roblox-player:1+launchmode:play+gameinfo:{ticket}+launchtime:{}+placelauncherurl:{}+browsertrackerid:{tracker}+robloxLocale:en_us+gameLocale:en_us+channel:",
        now.as_millis(),
        urlencoding::encode(&launcher)
    )
}

fn non_empty(v: &str) -> Option<&str> {
    Some(v.trim()).filter(|s| !s.is_empty())
}
