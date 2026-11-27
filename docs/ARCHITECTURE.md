# Catetin — Full Architecture

A semi-automatic money tracker. It reads payment notifications on the phone,
guesses what the money was spent on, and asks the user only when it is unsure.

Honest scope note: core capture is Android-only (iOS does not allow reading other
apps' notifications). Cash spending and unknown merchants need a one-tap confirm.
No bank passwords or OTP are ever requested. Bank linking by a licensed aggregator
(Brick, Ayoconnect) is out of scope for a portfolio build.

---

## 1. The chosen stack

| Part | Choice | Job it does |
|---|---|---|
| Mobile app | Flutter (Android) | Read notifications, show UI, local DB |
| On-phone DB | SQLite (Drift) | Works offline, data stays on phone |
| Backend framework | NestJS (TypeScript) | API, auth, sync, analytics |
| Database | PostgreSQL | Relational store for money data |
| ORM | Prisma | Safe queries + migrations |
| Queue + cache | Redis + BullMQ | Buffer incoming events, run parsing jobs |
| Auth | JWT access + refresh | Secure login |
| Email receipts (optional) | Gmail API (OAuth) | Item-level detail for online orders |

---

## 2. The full flow

```
Money leaves wallet/bank
        |
        v
Phone gets a notification  ──►  Flutter NotificationListener reads text
        |
        v
Parser on phone: amount + merchant + guess category
        |
   clear? ──yes──► save to local SQLite  ──► show in app
        |
        no
        v
Ask the user: "Rp50.000 tadi untuk apa?"  (push + in-app)
        |
        v
User taps a category  ──► save + remember rule for next time
        |
        v
(When online) sync local rows  ──►  NestJS API  ──►  PostgreSQL
                                        |
                                        v
                                   Redis queue runs heavy jobs:
                                   - re-categorize with better rules
                                   - detect subscriptions (recurring)
                                   - match bank line + store email receipt
```

---

## 3. Components, one by one

### 3.1 Flutter app (the phone)
- `NotificationListenerService` (via a Flutter plugin) receives each payment notification.
- A local parser extracts amount and merchant with regex + a keyword map.
- Writes every transaction to **SQLite** so the app works with no internet.
- A sync worker pushes new/changed rows to the backend when online.

Why on-phone first: money data stays private, app is instant, and it works offline.

### 3.2 NestJS backend (the server)
Modules:
- `auth` — register, login, JWT refresh.
- `transactions` — receive synced rows, return history.
- `categories` — category list + user's learned rules.
- `rules` — keyword→category map, per user, learns over time.
- `subscriptions` — recurring-charge detection results.
- `receipts` — optional Gmail receipt matching.
- `sync` — pull/push endpoint with "changed since" timestamps.

Why NestJS: clear module structure, full TypeScript, built-in validation, guards,
and testing. It stays tidy as features grow.

### 3.3 PostgreSQL (the data)
Money is relational: user → accounts → transactions → category. SQL gives correct
sums, reports, and recurring-pattern queries. ACID matters so totals never corrupt.

### 3.4 Redis + BullMQ (the queue)
Buffers bursts of events and runs slow work off the request path (details in §5).

---

## 4. Database schema (core tables)

```sql
users        (id, email, password_hash, created_at)
accounts     (id, user_id, name, type)          -- e.g. "GoPay", "BCA"
categories   (id, user_id, name, icon, is_default)
transactions (id, user_id, account_id, amount, currency,
              merchant_raw, category_id, occurred_at,
              source,            -- notification | manual | email
              confidence,        -- 0..1 guess strength
              needs_review,      -- true when category unsure
              created_at, updated_at)
rules        (id, user_id, keyword, category_id, hits)  -- learned mapping
subscriptions(id, user_id, merchant, amount, period_days,
              next_due, last_seen)
sync_log     (id, user_id, device_id, last_synced_at)
```

Prisma mirrors these as models with relations and migrations.

---

## 5. Why Redis (the real reasons)

Redis is not decoration here. Four concrete jobs:

1. **Burst buffer.** On payday a user can get many notifications fast. The phone
   dumps them to the API; the API drops each into a Redis queue and answers
   instantly. Workers process them one by one. No request waits on slow work.

2. **Heavy jobs off the request path.** Re-categorizing history, detecting
   subscriptions, and matching email receipts are slow. Run them as background
   jobs (BullMQ on Redis), not inside the user's request.

3. **Idempotency / de-dup.** The same notification can arrive twice (retry, resync).
   A short-lived Redis key per event id drops duplicates so money is not counted twice.

4. **Cache hot reads.** The dashboard totals ("spent this month") are read often.
   Cache them in Redis for seconds so Postgres is not hit on every open.

Short version: Postgres is the source of truth; Redis keeps the app fast and safe
under bursts, and runs the slow analysis without blocking the user.

You do NOT need Redis on day one. Add it when you add background analysis and sync
at scale. For a first portfolio version, NestJS + Postgres alone is fine.

---

## 6. NestJS vs ASP.NET for THIS app

Both are excellent. Here is the honest comparison for this specific app and for you.

| Dimension | NestJS (Node/TS) | ASP.NET Core (C#) |
|---|---|---|
| Same language as Flutter side? | Closer (TS ↔ Dart feel similar) | No (C# is separate) |
| Your current skill | Strong (you know Node, Nest, Prisma) | Learning |
| Queue/background jobs | BullMQ (clean, popular) | Hangfire / hosted services (also good) |
| ORM | Prisma (great DX) | EF Core (very mature) |
| Raw performance | Fast enough | Slightly faster under heavy load |
| Ecosystem for this app | Huge JS ecosystem | Huge .NET ecosystem |
| Job-market fit (Freeport) | Weaker | **Strong — they want C#/ASP.NET** |
| Build speed for you now | **Faster** | Slower (still learning) |

Verdict, two ways:

- **If the goal is the best app, fastest, with your current skill → NestJS.**
  You already know the stack, DX is great, and it fits this app perfectly.

- **If the goal is landing the Freeport ASP.NET job → ASP.NET Core.**
  The job explicitly wants C#/ASP.NET. Building this in ASP.NET proves the exact skill.

They want the same shape: controllers/modules, an ORM, JWT auth, a queue, Postgres
or SQL Server. The design above ports to ASP.NET almost 1:1 (NestJS module →
ASP.NET controller+service, Prisma → EF Core, BullMQ → Hangfire).

Honest recommendation: since this is a CV project for an ASP.NET job, there is a
strong case to build it in **ASP.NET Core** even though NestJS is faster for you.
If this app is instead your "show my own skill" project, use **NestJS**.

---

## 7. Build order (so it is always runnable)

1. Flutter app + SQLite + notification read + keyword parser (no server). Usable alone.
2. Add "ask when unsure" flow + learned rules on the phone.
3. Add backend (NestJS or ASP.NET): auth + sync + Postgres.
4. Add subscription detection as a background job.
5. Add Redis + BullMQ when bursts/scale appear.
6. (Optional) Gmail receipt matching for item-level detail.

Each step runs on its own, so the project is never broken half-way.
