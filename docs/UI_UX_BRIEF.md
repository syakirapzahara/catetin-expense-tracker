# Catetin — UI/UX Design Brief

## What is this app

**Catetin** is a semi-automatic expense tracker for Indonesian users.
It reads payment notifications on Android, guesses the spending category, and
asks the user only when it is unsure. The core value: no typing, honest totals.

One-line pitch: "It writes down your spending for you, and only bothers you when
it isn't sure."

---

## Target user

A young Indonesian adult (22–32) who gets paid to a bank account and spends daily
via GoPay, OVO, BCA, BNI, or debit/credit card. They want to know where their
money goes but quit every money app after a week because manual entry is too tedious.

Language: **Indonesian** throughout the app.

---

## Core concept (must inform every screen)

### Three transaction types
- **Pengeluaran (expense)** — money spent on something. Counts in totals.
- **Transfer** — money moved between the user's own wallets (bank → GoPay top-up).
  Does NOT count as spending. This is the #1 pain point: naive apps count a
  Rp100k top-up as spending, then the actual GoFood Rp45k purchase again = Rp145k
  shown but only Rp45k actually spent. Catetin fixes this.
- **Pemasukan (income)** — salary, refund, money in.

### Confidence & review
Every auto-captured transaction has a **confidence** score (0–100%).
- High → filed automatically, shown normally.
- Low → flagged **"Perlu Dicek"** (Needs Review) — shown as a grey slice in the
  donut and a nudge badge. The user taps to triage in one swipe.

### Learning
When a user confirms "this was Food", a rule is saved. Next time the same merchant
appears, it files automatically. The app gets smarter with use.

---

## Screen map (7 screens)

### 1. Home (`/`)
The main screen. Opens here every time.

**Content:**
- Month/year selector at the top (swipe left/right to change month).
- Large **donut chart** in the center:
  - Each colored slice = one spending category (Food, Transport, Shopping, Bills, etc.)
  - A distinct **grey/striped slice = "Perlu Dicek"** (not yet categorized).
  - Total spending amount in the center of the donut (Rp format, e.g. "Rp 1.240.000").
  - Tap a slice → opens Transactions filtered by that category.
- Below the donut: a **legend row** (category color dot + name + amount).
- **Nudge badge** (only visible when there are unreviewed items):
  `"3 transaksi perlu kategori (Rp220k)"` — tapping opens the Review screen.
- A simple **trend line or bar** below: spending per week this month.
  One sentence: "Bulan ini kamu keluar 18% lebih banyak dari bulan lalu."
- **FAB (Floating Action Button)**: add a transaction manually.

---

### 2. Transactions (`/transactions`)
Full list of all transactions.

**Content:**
- Filter bar: All | Pengeluaran | Pemasukan | Transfer | Perlu Dicek
- Search bar.
- Grouped by date (today, yesterday, then by date).
- Each row:
  - Category icon (colored) on the left.
  - Merchant name (bold) + category tag (small chip).
  - Date + time on the right.
  - Amount: red for expense, green for income, grey/italic for transfer.
  - If `needsReview`: a small amber dot or "?" badge on the row.
- Tap a row → Transaction Detail screen.

---

### 3. Review (`/review`)
Quick triage queue for unrecognized/uncertain transactions.

**Content:**
- Header: "X transaksi belum dikategorikan" with total Rupiah.
- One card at a time OR a list (designer's choice):
  - Merchant name + amount + date.
  - Current category guess (if any) + confidence percentage badge.
  - Row of category chips to tap (Food, Transport, Shopping, Bills, etc. + "Lainnya").
  - Swipe left = delete (wrong parse, ignore).
  - Tap a chip = confirm category → card disappears, next one appears.
- When queue is empty: full-screen success state ("Semua beres! ✓" with a friendly
  illustration).
- This screen can be reached from the Home nudge badge OR from the bottom nav.

---

### 4. Transaction Detail (`/transactions/:id`)
Full info for one transaction.

**Content:**
- Merchant name (large), amount (very large, colored by type).
- Category (editable inline — tap to change).
- Date, time, account used (e.g. "GoPay").
- Source badge: "Dari notifikasi" / "Manual" / "Dari email".
- Confidence indicator (only shown if < 80%).
- Note field (optional, user can type e.g. "makan siang bareng tim").
- If email receipt matched: **item list** (e.g. Shopee order lines).
- Delete button (with undo snackbar).

---

### 5. Wallets (`/wallets`)
Register the user's own bank/e-wallet accounts.

This powers transfer detection: if money moves between accounts in this list,
it is a transfer, not spending.

**Content:**
- List of registered accounts: icon + name + account type (bank / e-wallet / cash).
- Add button: name + type + optional last-4-digits.
- Toggle "Ini dompet saya sendiri" — only own wallets suppress double-counting.
- Explanation copy: "Daftarkan akun kamu agar transfer dompet tidak dihitung
  sebagai pengeluaran."

---

### 6. Insights (`/insights`)
Deeper analytics. Not the daily home — this is for when users want to explore.

**Content:**
- **Top 5 merchant** this month (bar chart or ranked list with logo/icon).
- **Langganan terdeteksi** (Subscriptions): a card per recurring charge showing
  merchant, amount, period (monthly/weekly), and next due date.
  Example: "Netflix · Rp54.000 · bulanan · jatuh tempo 15 Jan".
- **Bulan ini vs bulan lalu**: side-by-side bar or percentage diff per category.
- Month selector at top.

---

### 7. Settings (`/settings`)
**Sections:**
- **Notifikasi**: toggle notification access (opens Android permission screen),
  list of apps being read.
- **Kategori & Aturan**: see learned rules, edit/delete them.
- **Akun & Backup**: login/logout, sync toggle, last synced timestamp.
- **Privasi**: what data is stored, delete all data option.
- **Tentang**: version, GitHub link.

---

## Navigation

Bottom navigation bar with 4 tabs:
1. 🏠 Beranda (Home)
2. 📋 Transaksi (Transactions)
3. ✅ Review (badge count when items exist)
4. 💡 Insights

Settings reachable from a gear icon in the top-right of Home.

---

## Visual style direction

- **Audience**: Indonesian gen-Z / millennial. Friendly, not corporate.
- **Feel**: clean, calm, slightly playful. Not a bank app. Not a game.
- **Color**: the donut slices carry the most color. The rest of the UI should be
  mostly neutral (white/off-white or dark surface) so the chart pops.
- Suggested accent: one warm primary color (coral, teal, or sage — designer's choice).
- **Typography**: readable. At least 15sp for body. Amount figures should be large
  and bold — users scan for the number first.
- **Illustrations**: a simple, friendly empty-state illustration for the Review
  "all clear" state and for no-transactions-yet state.
- **Rounded corners everywhere** (cards, chips, buttons). No sharp edges.
- **Dark mode support** preferred.

---

## Key UX rules (non-negotiable)

1. **Minimum taps to triage.** The Review flow must be one tap per transaction,
   not a form.
2. **Totals must always be honest.** Never show a number that includes transfers.
   The donut must exclude transfers from its total.
3. **The grey "Perlu Dicek" slice is not a failure state.** It is a live to-do.
   It should feel approachable (badge + count + Rupiah), not alarming.
4. **Amounts in Rupiah format always.** `Rp 45.000` (dot as thousands separator).
   Never `45000` raw.
5. **Empty states must be friendly**, not blank. "Belum ada transaksi bulan ini" +
   a small illustration.
6. **No charts that require explanation.** If a user needs to read a legend to
   understand a chart, simplify the chart.

---

## What is already built (do not redesign, only design around)

The following logic already exists in code and must be respected:

| Feature | Notes |
|---|---|
| Transaction data model | id, amount, merchant, category, type (expense/transfer/income), confidence, needsReview, date |
| Category list | food, transport, shopping, bills, entertainment, health, education, transfer, income, uncategorized |
| Category colors & icons | already defined per category |
| Donut chart widget | exists in Flutter (fl_chart); redesign its look, not its data |
| Home screen (basic) | donut + nudge badge + transaction list |
| Review screen (basic) | list of needsReview transactions, confirm/delete |
| Notification capture (Android) | already wired |

---

## What to deliver

Please design full UI/UX for all 7 screens listed above. Include:

- Mobile screen mockups (Android-first; iPhone parity is nice to have).
- All key states for each screen: empty state, loaded state, loading state, error state.
- The Review screen: both the queue state and the "all clear" state.
- Interaction notes where the gesture/motion matters (swipe to delete, tap to
  expand, etc.).
- A consistent component system: cards, chips, buttons, badges, bottom nav.
- Rupiah number formatting throughout.
- Indonesian copy throughout (you may use a mix of casual Indonesian, the way
  a 25-year-old Jakarta resident would speak).

The app name is **Catetin** (casual Indonesian for "dicatat" = "noted down").
