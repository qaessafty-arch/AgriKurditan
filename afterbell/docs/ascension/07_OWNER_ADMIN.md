# 7. Owner administration architecture

> **Shelved (owner decision, 2026-12-14).** The game stays offline; the owner account, roles and dashboard will not be built. Kept for reference only.

Status: **Planned.** There is no backend, account system or dashboard yet.
Nothing here grants anyone any power until Stage 8 is built and tested.

## 7.1 Role hierarchy

| Role | Count | Can | Cannot |
|---|---|---|---|
| OWNER | exactly 1 | Everything below; grant and revoke SUPER ADMIN; view the full audit log; change protected configuration | Be removed or demoted by anyone in the dashboard |
| SUPER ADMIN | few | Grant ADMIN and below; economy and content changes; live ops | Touch OWNER; disable security controls; edit or delete audit records |
| ADMIN | some | Player management, content, events, announcements | Grant roles; economy currency grants above a set limit |
| MODERATOR | many | Mute, suspend (≤ 7 days), review reports, read chat context | Ban permanently; see payment or contact data |
| SUPPORT | many | Read profiles and progression; propose compensation (needs ADMIN approval) | Change anything directly |
| PLAYER | everyone | Play | Any admin action |

Permissions are checked **on the server for every admin request**, by role
and by named permission (`player.ban`, `economy.grant`, ...). The client and
the dashboard only hide buttons; hiding is not security.

## 7.2 Owner bootstrap

No hard-coded email or password, and the first registered account is **not**
the owner.

1. **Configure.** At deployment, the infrastructure owner sets one secret in
   the server's secret store: `OWNER_IDENTITY`, the identity provider's
   **immutable subject ID** for the owner's account (for Google, the `sub`
   claim; for Apple, the `sub`; for Nakama email accounts, the Nakama user
   UUID after verification). Email may be shown for confirmation but is not
   the key.
2. **Authenticate.** The owner signs in to the dashboard through the
   identity provider (OIDC) with MFA enabled on that provider account.
3. **Verify server-side.** The admin API validates the ID token (signature,
   issuer, audience, expiry) and compares its `sub` with `OWNER_IDENTITY`.
4. **Bind.** A protected server operation `bootstrap_owner` inserts the
   OWNER role for that account inside one transaction. A database constraint
   (unique partial index on `role = 'owner'`) makes a second owner
   impossible.
5. **Audit.** The binding writes an audit record (actor = system,
   target = account, reason = "bootstrap").
6. **Idempotent.** Re-running with the same identity is a no-op; with a
   different identity it refuses unless run through the recovery procedure.
7. **No client path.** The game client has no code that can call it.

### Recovery

If the owner loses their account: the person who controls the
infrastructure (cloud console and secret store) changes `OWNER_IDENTITY` and
runs `bootstrap_owner --transfer` from a shell inside the deployment. The
transfer is audited, notifies the old owner's address, and requires the new
identity to sign in with MFA within 24 hours. There is no hidden backdoor,
secret URL or master password; control of the infrastructure is the root of
trust.

## 7.3 Dashboard

A separate web application (not part of the game client), served from its
own domain, with the "dark editorial operations console" identity: obsidian
surfaces, ivory type, restrained electric blue, dense tables.

| Section | Contents (all from real data; empty states say "no data", never sample numbers) |
|---|---|
| Overview | Registered players, online now, sessions, DAU/MAU, new registrations, D1/D7/D30 retention, match counts, server and DB health, error and crash rates, economy totals, open reports, security alerts |
| Players | Search; profile, progression, build, inventory; status history; mute/suspend/ban/unban; progression reset with reason; compensation grants; fraudulent reward revocation |
| Reports & moderation | Queue, context (chat excerpt, match), actions, history |
| World & content | Regions, portals, quests, bosses, enemies, NPCs, shops, items, abilities, skill trees, factions, events, collectibles: edits as versioned drafts → validate → publish → rollback |
| Economy | Currencies, loot tables, prices, drop rates, crafting costs, trade limits, seasonal rewards. Every change versioned and audited; player balances never changed silently (a grant is a ledger entry with a reason) |
| Live ops | Events, schedules, announcements, featured content, challenges, maintenance mode, feature flags |
| Infrastructure | API, DB, match and job health, latency, error logs (secrets redacted), auth failures, backup status and last restore test |
| Analytics | Chapter completion, region popularity, boss win rates, weapon and ability usage, progression curves, multiplayer engagement, crash trends, performance |
| Audit log | Owner-only full view |

### Protected settings

Authentication, permission checks, audit logging, rate limits and backups
are **not** feature flags. They cannot be switched off from the dashboard by
any role, including OWNER; changing them requires a deployment.

## 7.4 Audit log

- Fields: id, timestamp (server clock), actor account, actor role, action,
  target, reason (required for destructive actions), before, after, result,
  request id, source IP (hashed after 90 days).
- Storage: append-only table. The application's database role has INSERT
  and SELECT only; UPDATE/DELETE are revoked and a trigger rejects them.
  Daily export to write-once storage.
- Visibility: OWNER sees all; SUPER ADMIN sees non-security entries; others
  see their own actions.

## 7.5 Dashboard security

OIDC sign-in with MFA required for every admin role; 30-minute idle and
12-hour absolute session expiry; server-side session store with revocation;
SameSite=strict cookies plus CSRF tokens; rate limits on every admin
endpoint; destructive actions require typing the target's name and a
reason; no secrets ever sent to the browser.
