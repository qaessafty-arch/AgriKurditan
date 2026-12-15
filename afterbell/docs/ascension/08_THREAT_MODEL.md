# 8. Security threat model

> **Shelved (owner decision, 2026-12-14).** The game stays offline; the online services will not be built. Kept for reference only. Section 8.4 (signing keystore and asset licences) still applies.

Scope: the online game (Nakama + PostgreSQL), the admin API and dashboard,
and the client builds. The offline game has no server to attack; its only
assets are the signing keystore and the player's own saves.

## 8.1 Assets

| Asset | Why it matters |
|---|---|
| Release signing keystore | Whoever holds it can ship updates that phones accept as AFTERBELL |
| OWNER and admin accounts | Full control of players, economy and content |
| Player accounts and inventories | Player trust; real-money value if trading or purchases arrive |
| Economy integrity | Duplication or free currency destroys progression |
| Personal data (account IDs, emails, chat, IPs) | Legal obligations (GDPR and similar) |
| Server secrets (DB password, Nakama server key, OIDC client secret) | Total compromise |
| Audit log | Accountability; must survive an admin compromise |
| Availability | Players cannot play online during outages |

## 8.2 Attackers

Cheating players with modified clients; account thieves (phishing,
credential stuffing); malicious or compromised admins; spammers and abusive
players; opportunistic attackers scanning public endpoints; someone with a
stolen phone or laptop.

## 8.3 Threats and mitigations (STRIDE)

| # | Threat | Mitigation | Verified by |
|---|---|---|---|
| S1 | Spoofing the owner by registering first or with the owner's email | Owner bound to the provider's immutable `sub` set in deployment secrets (07) | Bootstrap tests: first account ≠ owner; matching email with wrong `sub` refused |
| S2 | Admin session theft | OIDC + MFA, short sessions, server-side revocation, SameSite cookies | Session expiry and revocation tests |
| T1 | Modified client sends forged damage, rewards or inventory | Server authority for all outcomes (06) | Anti-cheat test client |
| T2 | Tampered local save uploaded online | One-time validated import with clamping; afterwards server-only | Import test with an edited save |
| T3 | Editing or deleting audit records | Append-only table, revoked UPDATE/DELETE, daily WORM export | DB permission test |
| R1 | Admin denies having made a change | Every privileged action audited with request id and reason | Audit coverage test: every admin endpoint writes an entry |
| I1 | Secrets in the repo, client build or dashboard | Secrets only in the secret store; CI secret scan; dashboard redacts env | Grep of the APK and repo in CI |
| I2 | Leaking player personal data via admin views | Role-scoped fields; MODERATOR sees no contact data | Permission matrix tests |
| D1 | Request floods on login, RPCs, chat | Rate limits per IP and per account; Nakama limits; CDN/WAF in front | Load test |
| E1 | ADMIN grants themselves SUPER ADMIN or OWNER | Role grants checked server-side: only higher roles grant, OWNER untouchable | Privilege escalation tests |
| E2 | Dashboard toggle disables security | Security controls are not flags (07 §7.3) | Config schema test |
| E3 | Trading race duplicates items | Single DB transaction with row locks; idempotency keys | Parallel trade test |

## 8.4 Supply chain and build

- Only CC0 or licensed assets; licences recorded in `../ASSETS.md`.
- Pin the Nakama server and client versions; update deliberately.
- The release keystore never enters git; back it up offline in two places.
- CI builds from a clean checkout; the APK is verified with `apksigner`.

## 8.5 Privacy

Collect only what the game needs: account ID, display name, provider email
for recovery, gameplay telemetry without device identifiers beyond what the
store requires. Publish a privacy policy before any online launch; support
account and data deletion requests through the dashboard (audited).
