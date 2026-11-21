# Cloudflare in front of valkyriehub.net (DDoS / botnet)

Chain after setup: `client → Cloudflare → Plesk (nginx) → Passenger (Next)`.

Three layers; all three are required, and **the code change
(`lib/client-ip.ts`, reads `CF-Connecting-IP`) must not go live before layer 2**
— without the origin lock, that header is forgeable (see note at the end).

Every value and claim below is from the cited Cloudflare docs (checked
2026-11-03). Dashboard labels drift; verify in your own dashboard before relying
on an exact menu name.

## Layer 1 — proxy the domain through Cloudflare

1. Add `valkyriehub.net` to Cloudflare, then at the registrar change the
   nameservers to the pair Cloudflare assigns.
2. DNS records for `www` and the apex: **Proxied** (orange cloud). Grey-cloud
   records bypass Cloudflare and get no protection.
3. **SSL/TLS → Overview → Full (strict):** Cloudflare validates the origin
   certificate, so the origin must present a cert from a trusted CA (Plesk's
   Let's Encrypt cert qualifies) or a Cloudflare Origin CA cert.
   https://developers.cloudflare.com/ssl/origin-configuration/ssl-modes/full-strict/

## Layer 2 — lock the origin (most important)

Without this an attacker hits the Plesk IP directly, skips Cloudflare entirely,
and the DDoS/bot layer is void. Cloudflare's own guidance: to confirm traffic
really came from your zone, use Authenticated Origin Pulls or Cloudflare Tunnel.
https://developers.cloudflare.com/fundamentals/reference/http-headers/#cf-connecting-ip

### Option A — nginx IP allowlist (simplest on Plesk)

Allow 443 only from Cloudflare's published ranges, deny the rest. Plesk →
domain → **Apache & nginx Settings → Additional nginx directives**, inside the
server block:

```nginx
# Cloudflare IPv4 (https://www.cloudflare.com/ips-v4 — checked 2026-11-03)
allow 173.245.48.0/20;
allow 103.21.244.0/22;
allow 103.22.200.0/22;
allow 103.31.4.0/22;
allow 141.101.64.0/18;
allow 108.162.192.0/18;
allow 190.93.240.0/20;
allow 188.114.96.0/20;
allow 197.234.240.0/22;
allow 198.41.128.0/17;
allow 162.158.0.0/15;
allow 104.16.0.0/13;
allow 104.24.0.0/14;
allow 172.64.0.0/13;
allow 131.0.72.0/22;
# Cloudflare IPv6 (https://www.cloudflare.com/ips-v6 — checked 2026-11-03)
allow 2400:cb00::/32;
allow 2606:4700::/32;
allow 2803:f800::/32;
allow 2405:b500::/32;
allow 2405:8100::/32;
allow 2a06:98c0::/29;
allow 2c0f:f248::/32;
deny all;
```

Cloudflare publishes these ranges at https://www.cloudflare.com/ips/ ; re-pull
`ips-v4` / `ips-v6` when they change (rare). A server firewall (Plesk Firewall,
ufw, iptables) restricting 80/443 to the same ranges works too.

Verify from an outside host that a direct hit is refused:

```bash
curl -I --resolve www.valkyriehub.net:443:<ORIGIN_IP> https://www.valkyriehub.net/
```

### Option B — Authenticated Origin Pulls (stronger, add on top of A)

Cloudflare presents a client certificate the origin verifies, so only
Cloudflare can complete the TLS handshake even if someone learns the origin IP.

1. Download Cloudflare's **AOP certificate** (this is NOT the Origin CA cert) and
   place it on the origin, e.g. `/etc/nginx/certs/cloudflare-aop.pem`.
2. In the nginx directives add, first in test mode:
   ```nginx
   ssl_client_certificate /etc/nginx/certs/cloudflare-aop.pem;
   ssl_verify_client optional;
   ```
   Once confirmed working, switch to `ssl_verify_client on;` to enforce.
3. Enable global AOP in the dashboard: **SSL/TLS → Origin Server →
   Authenticated Origin Pulls**.

https://developers.cloudflare.com/ssl/origin-configuration/authenticated-origin-pull/set-up/global/

### Option C — Cloudflare Tunnel (strongest)

Run `cloudflared` on the origin; the origin opens no public 80/443 at all.
More setup; pick this if you can keep a daemon running on the Plesk box.
https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/

## Layer 3 — bot / DDoS settings on the Cloudflare dashboard

### HTTP DDoS Attack Protection (L7) — all plans, always on

Can't be turned off, only tuned. Non-Enterprise accounts get one override and
can change **action** and **sensitivity level** (not the expression). Dashboard:
open the HTTP DDoS managed ruleset config and set action + sensitivity (raise to
High if you are not expecting huge legitimate spikes).
https://developers.cloudflare.com/ddos-protection/managed-rulesets/http/

### Bots

- **Free plan:** only **Bot Fight Mode** (a single on/off toggle, not
  customizable, cannot be skipped with rules).
- **Pro / Business / Enterprise:** **Super Bot Fight Mode** — per-category
  actions. Pro can act on *Definitely automated* and *Verified bots*; acting on
  *Likely automated* needs Business+. Dashboard: **Security → Settings**, filter
  by Bot traffic, enable Super Bot Fight Mode, choose allow/block/challenge per
  category.
  https://developers.cloudflare.com/bots/get-started/super-bot-fight-mode/
  https://developers.cloudflare.com/bots/plans/pro/

### Rate limiting rules (WAF)

- **Free plan:** one rule, counting by IP, preset to 5 requests / 10 s, action
  Block for 10 s, default response 429. Custom response needs Pro+; counting by
  response code (e.g. only 401/403) needs Business+.
- Dashboard: **Security → Security rules → Create rule → Rate limiting rules.**
- Put the rule on a hot abuse path first — `/api/whitelist/check`,
  `/api/kaitan/report`, `/api/topup/*`. The app already rate-limits these
  (`lib/rate-limit.ts`); the edge rule keeps floods off the origin entirely.
  https://developers.cloudflare.com/waf/rate-limiting-rules/create-zone-dashboard/

## Why the code change — and the ordering rule

`CF-Connecting-IP` holds the real client IP and is only sent on traffic from
Cloudflare's edge to the origin; through Cloudflare, `X-Forwarded-For` becomes a
list (visitor + each proxy), so Cloudflare recommends origins read
`CF-Connecting-IP` instead.
https://developers.cloudflare.com/fundamentals/reference/http-headers/#cf-connecting-ip

`lib/client-ip.ts` now prefers `CF-Connecting-IP`, falling back to the old
`X-Forwarded-For` last-entry logic for before Cloudflare is enabled. Before the
switch, the last `X-Forwarded-For` entry was the true client (Plesk's nginx
appended it); behind Cloudflare that entry becomes a Cloudflare edge IP, so
per-IP rate limiting would collapse onto a handful of addresses without this
change.

**Ordering rule:** a request sent straight to the origin can forge
`CF-Connecting-IP`. It is trustworthy *only* because layer 2 stops non-Cloudflare
traffic from reaching the origin. Deploy the `lib/client-ip.ts` change only
once layer 2 is live — never before.
