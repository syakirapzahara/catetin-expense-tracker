# Catetin — Full Project Context (for an AI assistant)

> Paste this whole file to any AI as context. It describes an app called
> **Catetin**: what it is, who it is for, the architecture, the data model, the
> four hard algorithms, what is already built, and the full build plan.
> Everything a coding assistant needs to help build, review, or extend it.

---

## 0. TL;DR

**Catetin** = a semi-automatic expense tracker for Indonesian users.
It reads payment notifications on Android, guesses the spending category, and asks
the user only when it is unsure. No tedious manual entry, and totals stay honest
(wallet top-ups are not double-counted).

One-line pitch: *"It writes down your spending for you, and only bothers you when
it isn't sure."*

The engineering value is in **four hard problems**, not CRUD:
1. Transfer matching (no double counting of wallet top-ups).
2. Subscription detection (recurring-charge mining, robust statistics).
3. Offline-first sync (delta sync, conflict resolution, tombstones).
4. Learning categorizer (rules → keyword map → on-device Naive-Bayes → ask-and-learn).

"Catetin" is casual Indonesian for *dicatat* = "noted down". App language: Indonesian.

---

## 1. The problem and the user

### The pain
Most money trackers fail for one reason: people get tired of typing every expense,
and quit after a week. Catetin removes manual entry by capturing spending
automatically from phone notifications, and only asks when a transaction is ambiguous.

### Target user
A young Indonesian adult (22–32) paid to a bank account, spending daily via GoPay,
OVO, BCA, BNI, or debit/credit card. Wants to know where money goes, but hates
manual logging.

| User pain | What Catetin does |
|---|---|
| Forgets to log spending | Auto-captures from notifications |
| Too lazy to type | Only asks when unsure — one tap |
| Doesn't know where money went | Donut chart by category, instantly |
| Quits after a week | Low effort → keeps using |
| Confused by top-ups | Transfers excluded, totals stay honest |

---

## 2. Core concepts (these shape everything)

### 2.1 Three transaction types (prevents double counting)
- **Expense** — money spent on something (GoFood Rp50k). **Counts** in totals.
- **Transfer** — money moved between the user's OWN wallets (Bank → GoPay top-up).
  **Does NOT count** as spending.
- **Income** — money in (salary, refund). Separate bucket.

### 2.2 Confidence & review
Every auto-captured row gets a **confidence** (0–1) and a category guess.
- High confidence → filed automatically.
- Low confidence → flagged `needs_review` → shown as a special grey slice in the
  donut + a gentle nudge badge.

### 2.3 Learning
When the user answers "this was Food", a **rule** is saved (keyword → category).
Next time the same merchant appears, confidence is high and no question is asked.
The app gets smarter with use.

---

## 3. Honest scope (limits, stated on purpose)

- **Auto-capture is Android-only.** iOS blocks reading other apps' notifications.
  On iOS the plan is a semi-automatic path: iOS Shortcuts + email receipts + manual.
- **Cash and unknown merchants** need a one-tap confirm.
- **No bank passwords or OTP** are ever requested. Real bank linking would need a
  licensed aggregator (Brick / Ayoconnect) and is out of scope for a portfolio build.
- **Data stays on-device by default**; sync is opt-in.
- Notification text only supports **coarse categories**; item-level detail (e.g.
  Shopee order lines) needs the email receipt path.

---

## 4. Architecture

### 4.1 Stack

| Part | Choice | Job it does |
|---|---|---|
| Mobile app | Flutter (Android) | Read notifications, show UI, local DB |
| On-phone DB | SQLite (Drift) | Works offline, data stays on phone |
| Backend framework | NestJS (TypeScript) | API, auth, sync, analytics |
| Database | PostgreSQL | Relational store for money data |
| ORM | Prisma | Safe queries + migrations |
| Queue + cache | Redis + BullMQ (later) | Buffer bursts, run background jobs |
| Auth | JWT access + refresh | Secure login |
| Email receipts (optional) | Gmail API (OAuth, read-only) | Item-level detail for online orders |

A separate **pure-logic package** (`packages/core`, TypeScript, no framework) holds
all the hard algorithms so they can be unit-tested on a laptop with no device or
server. This is deliberate: it is the first thing a recruiter can clone and run.

### 4.2 Full data flow

```
Money leaves wallet/bank
        |
        v
Phone gets a notification  ──►  Flutter NotificationListener reads text
        |
        v
Parser on phone: amount + merchant + direction + type guess + category guess
        |
   clear? ──yes──► save to local SQLite  ──► show in app + update charts
        |
        no
        v
Ask the user: "Rp50.000 tadi untuk apa?"  (push + in-app card)
        |
        v
User taps a category  ──► save + remember rule for next time
        |
        v
(When online) sync local rows  ──►  NestJS API  ──►  PostgreSQL
                                        |
                                        v
                                   Redis queue (later) runs heavy jobs:
                                   - re-categorize with better rules
                                   - detect subscriptions (recurring)
                                   - match bank line + store email receipt
                                   - de-dup, cache hot totals
```

### 4.3 Why this shape
- Phone-first = instant, private, works offline. Local SQLite = source of truth on device.
- Server = backup, login, multi-device, heavy analysis. Postgres = source of truth for sync.
- Redis only when scale/background jobs arrive (NOT day one).

### 4.4 Why Redis (the real reasons, when it is added)
1. **Burst buffer** — on payday many notifications arrive fast; API queues them and
   answers instantly, workers process one by one.
2. **Heavy jobs off the request path** — re-categorizing, subscription detection,
   receipt matching run as BullMQ background jobs.
3. **Idempotency / de-dup** — the same notification can arrive twice; a short-lived
   Redis key per event id drops duplicates so money is not counted twice.
4. **Cache hot reads** — "spent this month" is read often; cache it for seconds.

---

## 5. Database schema

```sql
users         (id, email, password_hash, created_at)
accounts      (id, user_id, name, type, is_own_wallet)   -- for transfer detection
categories    (id, user_id, name, icon, color, is_default)
transactions  (id, user_id, account_id, amount, currency,
               direction,          -- in | out
               type,               -- expense | transfer | income
               merchant_raw, category_id, note,
               occurred_at, source,       -- notification | manual | email
               confidence, needs_review,
               transfer_group_id,  -- links the two sides of a top-up
               version, updated_at, deleted,  -- sync columns (delta + tombstone)
               created_at)
rules         (id, user_id, keyword, category_id, type_hint, hits)
subscriptions (id, user_id, merchant, amount, period_days, next_due, last_seen)
receipts      (id, transaction_id, source_email, items_json, total)
sync_log      (id, user_id, device_id, last_synced_at)
```

Indexes that matter: `transactions [user_id, updated_at]` for delta sync.
Transaction ids are **UUIDs generated on the phone** so two devices never collide.

---

## 6. The four hard algorithms (the engineering value)

Everything here is language-neutral; it ports to Dart (phone) or TS/C# (server).

### 6.1 Transfer matching (no double counting)

**Problem.** A top-up from bank to e-wallet, then a purchase from that wallet, must
count as ONE expense, not two. Example:
```
Bank → top up GoPay Rp100.000   (money leaves bank)
GoPay → GoFood    Rp50.000      (money leaves GoPay)
```
Naive total = Rp150.000. Correct spending = Rp50.000.

**Algorithm (two-sided matching).** A new transaction is a transfer if there is a
pending opposite move that is near-equal in amount, close in time, and both accounts
are the user's own wallets.
```
INPUT: new transaction T (amount, direction, account, time)
STATE: short-lived "pending transfer" buffer (last ~10 min of own-wallet moves)

1. If T.account not an OWN wallet AND no wallet keyword -> not a transfer. Stop.
2. Candidate set C = pending moves where:
       C.direction != T.direction
       |C.amount - T.amount| <= tolerance   (fee tolerance)
       |C.time   - T.time|   <= window (~10 min)
3. C empty:
       top-up keyword to own wallet -> mark provisional transfer
       else push T to buffer, treat as normal for now
4. C has exactly one match M -> link T,M with same transfer_group_id; both type=transfer
5. C has many -> pick closest (time delta, then amount delta); still tied -> ask user once
```

**Edge cases:** admin fee (use tolerance, store the fee as its own tiny expense);
delayed notification (time window, not exact timestamp); two top-ups same amount
same minute (disambiguate by account pair, else ask + remember); one side has no
notification (fall back to keyword + user confirm).

**Complexity:** buffer is tiny (minutes of data), effectively O(1) per transaction.

### 6.2 Subscription detection (recurring-charge mining)

**Problem.** Find charges that repeat on a schedule (Netflix monthly, Spotify
monthly) and predict the next due date, without the user tagging anything.

**Algorithm.**
```
1. Normalize merchant text (uppercase, strip order ids/dates) -> key.
2. Group by key. Keep groups with >= 3 occurrences.
3. Sort by date, compute gaps (days between consecutive charges).
4. Compute MEDIAN gap and spread (MAD = median absolute deviation).
5. Classify period if gaps cluster near a cycle:
       ~7 weekly, ~30 monthly (28..31), ~90 quarterly, ~365 yearly
   AND amount is stable (small coefficient of variation).
6. Qualifies: next_due = last_date + median_gap;
   confidence = f(hit count, gap tightness, amount stability).
7. If next_due within N days -> remind the user.
```
**Why median + MAD, not mean:** one odd gap (a skipped month, a free trial) must
not drag the estimate. Median is robust to outliers.

**Edge cases:** price change (Rp49k→Rp54k, allow bounded drift); free trial then
paid (require ≥3 hits); annual vs monthly of same service (separate groups by
amount band); variable bills like electricity (regular gap but variable amount →
classify as "recurring bill (variable)", not a fixed subscription).

**Where it runs:** background job (this is where Redis/BullMQ earns its place),
not on the request path.

### 6.3 Offline-first sync with conflict resolution

**Problem.** The phone is the primary store (works offline). It syncs to the server,
maybe from more than one device. Two sides can edit the same transaction. Who wins
without losing data?

**Model.** Every row has `id` (UUID made on phone), `updated_at`, `version`,
`deleted` (tombstone). Each device stores `last_synced_at`.

**Sync (pull then push, delta only).**
```
PULL: ask server for rows changed since last_synced_at
      each incoming R: no local -> insert; else resolve(local, R) -> winner
PUSH: send local rows changed since last_synced_at
      server runs same resolve() against its copy
      server returns authoritative result + new server clock
      set last_synced_at = server clock
```

**Conflict rule `resolve(a, b)`** — last-writer-wins by `updated_at`, with
field-level merge for independent fields:
- `category_id` and user `note` are independent → if one side changed only the
  category and the other only the note, keep BOTH (field-level merge).
- Same field edited on both sides → newer `updated_at` wins.
- `deleted = true` (tombstone) beats an edit (a delete is intentional).
- Never hard-delete on sync; keep tombstones so deletes propagate and can be audited.

**Edge cases:** clock skew (trust the SERVER clock for ordering, not the phone's);
duplicate inserts from retry (UUID key + idempotency key makes re-send safe); large
first sync (page it with a cursor).

### 6.4 Learning categorizer (improves from user feedback)

**Problem.** Guess the category from short, messy notification text, and get better
every time the user corrects it, without a heavy ML model.

**Layers (first match wins).**
```
1. User rules (highest): exact/substring merchant -> category the user taught.
2. Built-in keyword map: GOFOOD/GRABFOOD->Food, GRAB/GOJEK->Transport,
   SHOPEE->Shopping, PLN/TOKEN/INDIHOME->Bills, TOPUP+own wallet->Transfer ...
3. Statistical fallback (light, on-device): Naive-Bayes-style score over tokens
   from the user's own past labeled transactions. P(category | tokens).
4. best score < threshold -> mark needs_review -> ask the user.
5. On the answer: create/strengthen a user rule, bump token counts, raise confidence.
```
**Confidence** blends: user-rule hit (high), keyword hit (medium-high), statistical
margin between top-1 and top-2 (scaled). Low margin → review.

**Edge cases:** ambiguous merchant (ShopeeFood vs Shopee → keep sub-keys, let the
correction sharpen a rule); cold start (lean on keyword map, stats warm up with
data); concept drift (newest user rule overrides older counts).

### How the four tell one story
Transfer matching = model money correctly. Subscription mining = signal in noise
(robust stats). Offline sync = distributed state (conflicts, clocks, idempotency).
Learning categorizer = a system that improves (feedback loop). Together: data
modeling, algorithms, distributed systems, and a feedback loop.

---

## 7. Screen map (7 screens, Indonesian UI)

1. **Home (Beranda)** — month selector, big donut chart (slice per category +
   grey "Perlu Dicek" slice + total in the center), legend, needs-review nudge
   badge, week trend line, FAB to add manually.
2. **Transactions (Transaksi)** — full list, filter (All/Pengeluaran/Pemasukan/
   Transfer/Perlu Dicek), search, grouped by date. Expense red, income green,
   transfer grey/italic. Tap → detail.
3. **Review** — one-tap triage queue for `needs_review` items; tap a category chip
   to confirm, swipe to delete; empty state = "Semua beres ✓".
4. **Transaction detail** — amount, merchant, date/time, account, source badge
   (notifikasi/manual/email), editable category, confidence, optional note, and
   receipt item list if an email matched.
5. **Wallets (Dompet)** — register own bank/e-wallet accounts; toggle "ini dompet
   saya" (powers transfer detection).
6. **Insights** — top 5 merchants, detected subscriptions with next-due date,
   month-vs-month comparison.
7. **Settings** — notification access, learned rules, account/backup/sync, privacy,
   about.

Bottom nav: Beranda · Transaksi · Review (with count badge) · Insights.
Settings via a gear icon on Home.

Visuals: friendly not corporate, donut carries the color, neutral surfaces,
large bold amounts, Rupiah format always (`Rp 45.000`), rounded corners, dark
mode, friendly empty states. (Full UI/UX spec is in `docs/UI_UX_BRIEF.md`.)

---

## 8. Build order (product-first, always runnable)

Ordered by what the app actually needs, not by what is flashiest. You cannot
"match transfers" before transactions exist, so the ledger comes first.

| # | Feature | Layer |
|---|---|---|
| 1 | Transaction ledger (CRUD + totals) | core |
| 2 | Categories (manual + keyword guess) | core |
| 3 | Notification capture → transaction | Android + core |
| 4 | Visual summary (donut, needs-review slice) | mobile UI |
| 5 | Transfer matching (no double counting) | core |
| 6 | Subscription detection | core |
| 7 | Backend + offline-first sync | backend |

Each step ships something that works on its own.

---

## 9. What is already built (as of now)

| Part | Status | Notes |
|---|---|---|
| `packages/core` domain types | ✅ built + tested | Transaction, Account, value types |
| Ledger (CRUD + totals) | ✅ built + tested | pure functions, immutable list |
| Categorizer (keyword map + learned rules) | ✅ built + tested | layered, first-match-wins |
| Notification parser | ✅ built + tested | parseRupiah, direction, merchant, parseNotification |
| Transfer matcher | ✅ built + tested | two-sided, time window, fee tolerance |
| Subscription detection | ✅ built + tested | median gap + MAD, period classify |
| Core unit tests | ✅ ~72 tests | run on a laptop, no device/server |
| Backend NestJS skeleton | ✅ skeleton | Prisma schema (6 tables), auth module (JWT access+refresh, guard, passport-jwt) |
| Mobile Flutter (Home + donut) | ✅ skeleton | donut widget, home screen, repository layer (in-memory) |
| Mobile Review screen | ✅ skeleton | triage queue wired to Home nudge |
| Android capture (Kotlin) | ✅ written | NotificationListenerService + MethodChannel/EventChannel bridge, in `mobile/android_src/` |
| CI / linter / Docker | ✅ added | GitHub Actions, ESLint+Prettier, docker-compose (Postgres) + backend Dockerfile |

**Not yet built:**
- Backend `transactions`, `sync`, `subscriptions` modules (only `auth` exists).
- Flutter scaffold (`flutter create`) not run — Android folder not generated yet;
  Kotlin files staged in `mobile/android_src/` ready to copy in.
- UI wired to real SQLite (currently in-memory repository).
- iOS Shortcuts path.
- Gmail receipt matching.
- Nothing installed/run yet (`npm install`, `flutter pub get`, tests not executed).

---

## 10. Monorepo layout

```
catetin-expense-tracker/
├── docs/                   # CONCEPT_AND_PLAN, ARCHITECTURE, DEEP_ALGORITHMS,
│                           # UI_UX_BRIEF, AI_CONTEXT_BRIEF (this file)
├── packages/core/          # PURE domain logic (TypeScript, no framework) + tests
│   └── src/  types.ts, ledger.ts, categorizer.ts, notification-parser.ts,
│             transfer-matcher.ts, subscriptions.ts, index.ts
├── backend/                # NestJS API + Prisma + Postgres (auth done, rest pending)
├── mobile/                 # Flutter app
│   ├── lib/  main.dart, models/, widgets/, screens/, data/, capture/, utils/
│   └── android_src/        # Kotlin capture files, staged for scaffold
├── .github/workflows/ci.yml
├── docker-compose.yml
└── README.md
```

---

## 11. Rules / conventions

- **Conventional Commits** (`feat`, `fix`, `chore`, `docs`, `test`, with scope like
  `feat(core)`), honest incremental history.
- Core logic is framework-free and unit-tested; backend/mobile wrap it, never
  re-implement the algorithms.
- Security: passwords bcrypt-hashed, money data behind per-user JWT, never ask for
  bank passwords/OTP, email receipts via read-only Gmail OAuth only.
- Honesty for interviews: "roads of auto-capture work on Android via
  NotificationListenerService; iOS blocks cross-app notification reading, so iOS
  uses Shortcuts + manual." State data limits plainly.

---

## 12. One-line pitches (CV / interview)

- "A money tracker that logs spending for you and only asks when it's unsure."
- "Auto-categorizes from phone notifications, shows a live donut of where money goes."
- "Handles wallet top-ups correctly so transfers never inflate your spending."
