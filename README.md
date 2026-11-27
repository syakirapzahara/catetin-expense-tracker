# Catetin

A semi-automatic money tracker. It reads payment notifications, guesses the
category, and asks the user only when it is unsure. Core value: no tedious manual
entry, honest totals (wallet top-ups are not double-counted).

> Status: early build. Domain core first, then backend, then mobile.

## Why this project

Most money trackers fail for one reason: people get tired of typing every expense.
Catetin captures spending automatically from phone notifications and only asks
the user when a transaction is ambiguous.

The engineering interest is in four hard problems, not in CRUD:

1. **Transfer matching** — a bank→e-wallet top-up plus a purchase from that wallet
   must count as ONE expense, not two. (Two-sided matching with a time window.)
2. **Subscription detection** — mine recurring charges with a robust period
   estimator (median gap + MAD).
3. **Offline-first sync** — phone is the source of truth; delta sync with
   conflict resolution and tombstones.
4. **Learning categorizer** — rules → keyword map → on-device Naive-Bayes →
   ask-and-learn feedback loop.

See `docs/` for the full design:
- `docs/CONCEPT_AND_PLAN.md`
- `docs/ARCHITECTURE.md`
- `docs/DEEP_ALGORITHMS.md`

## Honest scope

- Auto-capture is **Android-only** (iOS blocks reading other apps' notifications;
  iOS uses Shortcuts + email receipts as a semi-automatic path).
- Cash and unknown merchants need a one-tap confirm.
- No bank passwords or OTP are ever requested. Real bank linking would need a
  licensed aggregator (Brick/Ayoconnect) and is out of scope here.
- Data stays on-device by default; sync is opt-in.

## Repository layout

```
catetin-expense-tracker/
├── docs/                  # design docs (concept, architecture, algorithms)
├── packages/
│   └── core/              # PURE domain logic (TypeScript, no framework)
│       ├── src/
│       │   ├── types.ts            # Transaction, Account, value types
│       │   ├── ledger.ts           # step 1: add/list/edit/delete + totals
│       │   ├── transfer-matcher.ts # step 5: transfer matching (advanced)
│       │   └── index.ts
│       └── tests/
│           ├── ledger.test.ts
│           └── transfer-matcher.test.ts
├── backend/               # NestJS API + PostgreSQL (later)
└── mobile/                # Flutter app, Android capture first (later)
```

The **core** package holds framework-free logic so it can be unit-tested on a
laptop with zero devices or servers. That is the first thing a recruiter can run.

## Build order (product-first)

Built in the order the app actually needs, not by which feature is flashiest.
You cannot "match transfers" before transactions exist — so the ledger comes first.

1. **Transaction ledger (CRUD)** — add / list / edit / delete transactions,
   compute totals. The foundation everything else stands on. ← START HERE
2. **Categories** — assign a category (manual first), group totals by category.
3. **Notification capture** — turn a payment notification into a transaction.
4. **Visual summary** — donut by category, month total, "needs review" slice.
5. **Transfer matching** — stop wallet top-ups from double-counting. (advanced)
6. **Subscription detection** — mine recurring charges. (needs history)
7. **Backend + sync** — NestJS, Postgres, offline-first sync. (last)

The pure domain logic for steps 1, 2, 5, 6 lives in `packages/core` and is unit
tested on a laptop with no device or server. Steps 3–4 and 7 are app/backend work.

## Run the core tests (once Node is set up)

```
cd packages/core
npm install
npm test
```
