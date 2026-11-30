# Catetin Backend

NestJS + Prisma + PostgreSQL. The server is the source of truth for multi-device
sync and backup. The phone works offline and pushes/pulls deltas here.

## Layout

```
backend/
├── prisma/
│   └── schema.prisma     # User, Account, Category, Transaction, Rule, Subscription
├── src/
│   ├── main.ts           # bootstrap + global validation
│   ├── app.module.ts     # root module (feature modules plug in here)
│   ├── prisma/
│   │   └── prisma.service.ts
│   └── auth/             # register/login, JWT access + refresh
│       ├── auth.controller.ts
│       ├── auth.service.ts
│       ├── auth.module.ts
│       ├── jwt.strategy.ts
│       ├── jwt-auth.guard.ts
│       └── dto.ts
├── .env.example
├── package.json
└── tsconfig.json
```

## Planned modules (next)

Each mirrors a concept already built and tested in `packages/core`:

| Module | Uses from core | Job |
|---|---|---|
| `transactions` | ledger | CRUD + totals, scoped per user |
| `sync` | — | delta push/pull, conflict resolution, tombstones |
| `categories` / `rules` | categorizer | store learned rules, category list |
| `subscriptions` | subscriptions | background recurring-charge detection |

The hard logic lives in `@catetin/core` (pure, unit-tested). The backend wraps it
with HTTP, auth, and persistence — it does not re-implement the algorithms.

## Run (once Node + PostgreSQL are set up)

```
cd backend
cp .env.example .env         # fill DATABASE_URL and JWT_SECRET
npm install
npm run prisma:generate
npm run prisma:migrate
npm run start:dev
```

API endpoints so far:
- `POST /auth/register`  { email, password } → { accessToken, refreshToken }
- `POST /auth/login`     { email, password } → { accessToken, refreshToken }

## Security

- Passwords bcrypt-hashed; never stored or logged in plain text.
- All money data behind JWT auth, scoped to the owning user.
- The server NEVER accepts bank passwords or OTP. Real bank linking would use a
  licensed aggregator (Brick/Ayoconnect), out of scope for this build.
