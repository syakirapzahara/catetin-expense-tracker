# Catetin — Concept, Architecture & Flow (Full Plan)

A semi-automatic money tracker that reads payment notifications, guesses the
category, asks the user only when unsure, and shows friendly visuals (a donut
chart, trends, and a clear "needs review" slice).

Design goal: feel effortless to a normal person. They should open it and in 3
seconds understand "where did my money go this month".

Honest scope:
- Auto-capture is **Android-only** (iOS blocks reading other apps' notifications).
- Cash and unknown merchants need a one-tap confirm.
- **Top-up to your own e-wallet is a transfer, not spending** (no double counting).
- Never asks for bank passwords or OTP. Bank linking via a licensed aggregator
  (Brick/Ayoconnect) is out of scope for a portfolio build.

---

## 1. The idea in one line

"It writes down your spending for you, and only bothers you when it isn't sure."

The whole product is built around removing the #1 reason people quit money apps:

manual entry. We capture automatically, and make the rare manual step a single tap.

---

## 2. Who it is for & why they stay

| User pain | What Catetin does |
|---|---|
| Forgets to log spending | Auto-captures from notifications |
| Too lazy to type | Only asks when unsure — one tap |
| Doesn't know where money went | Donut chart by category, instantly |
| Quits after a week | Low effort → keeps using |
| Confused by top-ups | Transfers excluded, totals stay honest |

---

## 3. Core concepts

### 3.1 Three transaction types (prevents double counting)
- **Expense** — money spent on something (GoFood Rp50k). Counts.
- **Transfer** — money moved between the user's own wallets (Bank → GoPay top-up). Does NOT count.
- **Income** — money in (salary, refund). Separate bucket.

### 3.2 Confidence & review
Every auto-captured row gets a **confidence** (0–1) and a category guess.
- High confidence → filed automatically.
- Low confidence → flagged `needs_review` → shown as a special slice + a gentle nudge.

### 3.3 Learning
When the user answers "this was Food", we save a **rule** (keyword → category).
Next time the same merchant appears, confidence is high and no question is asked.

---

## 4. Architecture

Stack: **Flutter (Android) + SQLite on phone → NestJS API → PostgreSQL (+ Redis later)**.

```
┌─────────────────────────── PHONE (Flutter) ───────────────────────────┐
│  NotificationListener → Parser (amount, merchant, type, category guess) │
│         │                                                               │
│         ├─ clear  → save to SQLite → show in UI + update charts         │
│         └─ unsure → push "Rp? untuk apa?" → user taps → save + learn    │
│  Local SQLite = source of truth on device (works offline)              │
└───────────────────────────────┬───────────────────────────────────────┘
                                 │  sync when online
                                 ▼
┌─────────────────────────── SERVER (NestJS) ───────────────────────────┐
│  auth · transactions · categories · rules · subscriptions · receipts    │
│         │                                                               │
│         ▼                                                               │
│  PostgreSQL (truth for multi-device, backup, reports)                   │
│  Redis + BullMQ (later): burst buffer, subscription detection,          │
│                          receipt matching, de-dup, cached totals        │
└────────────────────────────────────────────────────────────────────────┘
```

Why this shape:
- Phone-first = instant, private, works offline.
- Server = backup, login, multi-device, heavy analysis.
- Redis only when scale/background jobs arrive (not day one).

---

## 5. Full data flow (step by step)

1. User pays (e-wallet or bank card).
2. Phone receives a notification.
3. `NotificationListenerService` hands the text to the parser.
4. Parser extracts: **amount**, **merchant_raw**, **direction** (in/out), and a
   **type guess** (expense / transfer / income) + **category guess**.
5. Transfer check: is this a top-up to a wallet the user owns? If yes → type = transfer.
6. Confidence check:
   - High → save as filed.
   - Low → save with `needs_review = true`.
7. UI updates immediately (local SQLite).
8. For `needs_review` rows, a push + an in-app card asks the user to pick a category
   (and optionally add a note/detail).
9. User's answer saves a **rule** so future matches are automatic.
10. When online, rows sync to NestJS → PostgreSQL. Background jobs later refine
    categories, detect subscriptions, and match email receipts for item detail.

---

## 6. The top-up / transfer problem (no double counting)

Example:
```
Bank → top up GoPay Rp100.000   (money leaves bank)
GoPay → GoFood    Rp50.000      (money leaves GoPay)
```
Naive total = Rp150.000. Correct spending = Rp50.000.

How we fix it:
1. User registers their own wallets once (BCA, GoPay, OVO…).
2. A debit whose destination is a user-owned wallet → **transfer**, excluded from spending.
3. Two-sided match (best): bank "Top up GoPay Rp100k @10:00" + GoPay "Saldo masuk
   Rp100k @10:00" → same amount, near time, one out + one in → merge into ONE transfer.
4. If unsure → ask: "Rp100.000 ke GoPay — top-up (pindah) atau pengeluaran?"
5. Only the GoFood Rp50.000 counts. Total is honest.

---

## 7. Visualizations (the part normal people love)

### 7.1 Donut chart — "Where my money went"
- A ring split by category: Food, Transport, Shopping, Bills, etc.
- Each slice = % of total spending this month.
- Tap a slice → drill into that category's transactions.
- **A distinct grey/striped slice = "Needs review"** — the % not yet categorized.
  This turns the unknown part into a visible, tappable to-do, not a hidden gap.

### 7.2 Needs-review nudge
- A small badge: "3 transactions need a category (Rp220k)".
- Tap → a quick swipe-through: each unknown transaction, pick a category in one tap.
- As the user clears them, the grey slice shrinks and the real categories grow.

### 7.3 Trend line — "This month vs last"
- A simple line/bar: spending per week.
- One sentence under it: "You spent 18% more than last month."

### 7.4 Per-transaction detail
Each row can be opened for detail:
- amount, merchant, date/time, account used
- category (editable), confidence, source (notif/manual/email)
- optional **note** the user adds ("lunch with team")
- if an email receipt matched: the **item list** (e.g. Shopee order lines)

### 7.5 Top merchants & subscriptions
- "Top 5 places you spend."
- "Recurring charges we found" (Netflix, Spotify) with next due date.

All charts auto-update as transactions arrive — the user builds nothing manually.

---

## 8. Screens (app map)

1. **Home** — this month total, donut chart, needs-review badge, trend line.
2. **Transactions** — list, filter by type/category, search.
3. **Review** — quick queue of uncategorized items (one-tap triage).
4. **Transaction detail** — full info + note + receipt items.
5. **Wallets** — register bank/e-wallet accounts (for transfer detection).
6. **Insights** — top merchants, subscriptions, month-vs-month.
7. **Settings** — notification access, privacy, backup/login, categories & rules.

---

## 9. Database schema (core)

```sql
users         (id, email, password_hash, created_at)
accounts      (id, user_id, name, type, is_own_wallet)      -- for transfer detection
categories    (id, user_id, name, icon, color, is_default)
transactions  (id, user_id, account_id, amount, currency,
               direction,          -- in | out
               type,               -- expense | transfer | income
               merchant_raw, category_id, note,
               occurred_at, source,       -- notification | manual | email
               confidence, needs_review,
               transfer_group_id,  -- links the two sides of a top-up
               created_at, updated_at)
rules         (id, user_id, keyword, category_id, type_hint, hits)
subscriptions (id, user_id, merchant, amount, period_days, next_due, last_seen)
receipts      (id, transaction_id, source_email, items_json, total)
sync_log      (id, user_id, device_id, last_synced_at)
```

---

## 10. Category guessing (the "brain")

Rule engine on the phone:
1. Normalize the merchant text (uppercase, strip noise).
2. Match against a keyword map:
   - GoFood / GrabFood / Shopee Food → **Food**
   - Grab / Gojek (ride) → **Transport**
   - Shopee / Tokopedia / Lazada → **Shopping**
   - PLN / Token / Indihome → **Bills**
   - Top Up / Isi Saldo + own wallet → **Transfer**
3. Match user's learned `rules` first (they override defaults).
4. No match → low confidence → `needs_review` → ask the user.
5. Save the answer as a new rule (confidence climbs over time).

Honest line for interviews: "Rule-based + learned-from-user categorization;
notification text only supports coarse categories, item-level detail needs the
email receipt." This shows you know the data's limits.

---

## 11. Security & privacy (non-negotiable)

- Money data is sensitive. Store on-device (SQLite); sync only with clear consent.
- Backend data behind JWT login; encrypt at rest.
- **Never** request bank/e-wallet passwords or OTP.
- Email receipts only via Gmail OAuth, read-only, limited to chosen senders;
  never store raw email bodies on the server.

---

## 12. Build order (always runnable)

1. Flutter + SQLite + notification read + keyword parser + donut chart. (Usable alone.)
2. Needs-review queue + learning rules.
3. Transfer vs expense (own-wallet registration + two-sided match).
4. Backend: auth + sync + PostgreSQL.
5. Subscription detection (+ Redis/BullMQ when needed).
6. Optional: Gmail receipt matching for item-level detail.

Each step ships something that works on its own.

---

## 13. One-line pitches (for your CV / interview)

- "A money tracker that logs spending for you and only asks when it's unsure."
- "Auto-categorizes from phone notifications, shows a live donut of where money goes."
- "Handles wallet top-ups correctly so transfers never inflate your spending."
