# Catetin — Deep Technical Design (the parts that impress)

This doc covers the 4 hard problems that move Catetin from a CRUD app to an
engineering project worth talking about in an interview. Each section has: the
problem, the algorithm, edge cases, complexity, and the interview talking point.

The four:
1. Top-up / transfer matching (no double counting)
2. Subscription detection (recurring-charge mining)
3. Offline-first sync with conflict resolution
4. Learning categorizer (rules that improve from user feedback)

Everything here is language-neutral; it ports to Dart (phone) or C#/TS (server).

---

## 1. Top-up / Transfer Matching

### Problem
A top-up from bank to e-wallet, then a purchase from that wallet, must count as
ONE expense, not two. Bank says "money out Rp100k", wallet says "money in Rp100k"
— same money. Counting both inflates spending.

### Core idea
Find pairs of transactions that are really two sides of ONE internal transfer:
- opposite direction (one out, one in)
- (near) equal amount
- close in time
- both belong to the user's OWN wallets

### Algorithm (two-sided matching)

```
INPUT: new transaction T (amount, direction, account, time)
STATE: a short-lived "pending transfer" buffer (last ~10 min of own-wallet moves)

1. If T.account is not an OWN wallet AND T has no wallet keyword -> not a transfer. Stop.
2. Build candidate set C = pending moves where:
       C.direction != T.direction
       |C.amount - T.amount| <= tolerance        # see fees below
       |C.time   - T.time|   <= window (e.g. 10 min)
3. If C is empty:
       - If T text has a top-up keyword to an own wallet -> mark provisional transfer.
       - Else push T into the pending buffer, treat as normal for now.
4. If C has exactly one match M:
       - Link T and M with the same transfer_group_id.
       - Set both type = transfer (excluded from spending).
5. If C has many matches:
       - Pick the closest by (time delta, then amount delta).
       - If still tied -> ask the user once.
```

### Edge cases (this is what senior reviewers probe)
- **Admin fee.** Bank debits Rp100,500, wallet credits Rp100,000. Use a tolerance
  (absolute Rp X or a small %) and store the fee as its own tiny expense.
- **Delayed notification.** Wallet credit can arrive minutes late. Hence the time
  window, not exact timestamp.
- **Two top-ups same amount same minute.** Disambiguate by account pair; if still
  ambiguous, ask the user (and remember the answer as a rule).
- **Partial text.** If one side never produces a notification, fall back to the
  keyword rule ("Top Up GoPay") + user confirm.

### Complexity
Buffer is tiny (minutes of data). Each insert is O(k) over a handful of pending
rows. Effectively O(1) per transaction.

### Interview talking point
"Naive trackers double-count wallet top-ups. I model money movement as typed
events and run a bounded-window two-sided matcher with a fee tolerance, falling
back to keyword rules + a single user confirmation when matching is ambiguous."

---

## 2. Subscription Detection (recurring-charge mining)

### Problem
Find charges that repeat on a schedule (Netflix monthly, Spotify monthly) among
all transactions, and predict the next due date — without the user tagging them.

### Core idea
Group transactions by a normalized merchant, then look for a regular GAP between
dates and a stable amount. A stable gap + stable amount = a subscription.

### Algorithm

```
1. Normalize merchant text (uppercase, strip order ids/dates) -> key.
2. Group transactions by key. Keep groups with >= 3 occurrences.
3. For each group, sort by date. Compute gaps (days between consecutive charges).
4. Compute median gap and gap spread (e.g. MAD = median absolute deviation).
5. Classify period if gaps cluster near a known cycle:
       ~7  -> weekly
       ~30 -> monthly         (accept 28..31)
       ~90 -> quarterly
       ~365-> yearly
   AND amount is stable (coefficient of variation small, allow small price changes).
6. If it qualifies:
       next_due = last_date + median_gap
       confidence = f(number of hits, gap tightness, amount stability)
7. Flag upcoming: if next_due within N days -> remind the user.
```

Why **median**, not mean: one odd gap (a skipped month, a free trial) must not
drag the estimate. Median + MAD is robust to outliers.

### Edge cases
- **Price change** (Rp49k -> Rp54k): allow a bounded amount drift, keep the group.
- **Free trial then paid**: first gap may be irregular; require >=3 hits so one
  odd gap doesn't break detection.
- **Annual vs monthly** of the same service: treat as separate groups by amount band.
- **Variable bills** (electricity): gap is regular but amount varies a lot ->
  classify as "recurring bill (variable)", not a fixed subscription.

### Complexity
Grouping O(n). Per group, sort + gap scan O(m log m). Runs as a background job
(this is where Redis/BullMQ earns its place), not on the request path.

### Interview talking point
"I mine recurring charges with a robust period estimator — median gap plus MAD so
a skipped cycle doesn't poison the estimate — and separate fixed subscriptions
from variable recurring bills by amount dispersion."

---

## 3. Offline-First Sync with Conflict Resolution

### Problem
The phone is the primary store (works with no internet). Later it syncs to the
server, maybe from more than one device. Two sides can edit the same transaction.
Who wins, without losing data?

### Core idea
Every record carries a version and an updated_at. Sync exchanges only changes
since the last sync (a "delta"), and conflicts resolve by a clear, written rule.

### Model
- Each row: `id` (UUID made on the phone, so no id collisions), `updated_at`,
  `version`, `deleted` (soft delete / tombstone).
- Each device stores `last_synced_at`.

### Sync algorithm (pull then push)

```
PULL:
  ask server for all rows changed since last_synced_at
  for each incoming row R:
      local = find(R.id)
      if no local            -> insert R
      else resolve(local, R) -> keep winner

PUSH:
  send all local rows changed since last_synced_at
  server runs the same resolve() against its copy
  server returns authoritative result + new server clock
  set last_synced_at = server clock
```

### Conflict rule `resolve(a, b)`
Pick a deterministic policy and state it. Catetin uses **last-writer-wins by
`updated_at`, with field-level merge for the two independent fields**:
- `category_id` and user `note` are independent -> if one side changed only the
  category and the other only the note, keep BOTH changes (field-level merge).
- For the same field edited on both sides -> newer `updated_at` wins.
- `deleted = true` (tombstone) beats an edit (a delete is intentional).
- Never hard-delete on sync; keep tombstones so a delete propagates and can be audited.

### Edge cases
- **Clock skew** between phone and server: trust the SERVER clock for ordering
  (attach it on push), not the phone's wall clock.
- **Duplicate inserts** from a retry: UUID primary key + an idempotency key makes
  re-send safe (also used in the Redis de-dup).
- **Large first sync**: page it; sync in batches with a cursor.

### Interview talking point
"Offline-first with UUID keys, delta sync on updated_at, tombstones for deletes,
and last-writer-wins with a field-level merge for independent fields. I order by
the server clock to survive device clock skew."

---

## 4. Learning Categorizer (improves from user feedback)

### Problem
Guess the category from short, messy notification text, and get better every time
the user corrects it — without shipping a heavy ML model.

### Core idea
A layered classifier: fast deterministic rules first, then a light statistical
fallback, then ask the user and LEARN from the answer.

### Layers (first match wins)

```
1. User rules (highest priority):
     exact/substring merchant -> category the user taught before.
2. Built-in keyword map:
     GOFOOD/GRABFOOD -> Food ; GRAB/GOJEK -> Transport ; SHOPEE -> Shopping ...
3. Statistical fallback (light, on-device):
     a Naive-Bayes-style score over tokens seen in past labeled transactions.
     P(category | tokens) from the user's own history counts.
4. If best score < threshold -> mark needs_review -> ask the user.
5. On the user's answer:
     - create/strengthen a user rule (merchant -> category)
     - increment token counts for the statistical layer
     - raise confidence for next time
```

Why layered: rules give instant, explainable results; the statistical layer
generalizes to merchants with no exact rule; the ask-and-learn loop makes accuracy
climb with use. It stays on-device, private, and cheap.

### Confidence
`confidence` blends: did a user rule hit (high), keyword hit (medium-high),
statistical margin between top-1 and top-2 category (scaled). Low margin -> review.

### Edge cases
- **Ambiguous merchant** ("Shopee" could be Shopping or Food via ShopeeFood):
  keep merchant sub-keys; let the user's correction create a sharper rule.
- **Cold start** (no history): rely on the keyword map; the statistical layer
  warms up as data arrives.
- **Concept drift** (a cafe you now treat as "work expense"): newest user rule
  overrides older counts.

### Interview talking point
"A layered categorizer: deterministic user rules, a keyword map, then an on-device
Naive-Bayes fallback over the user's own history, with an ask-and-learn loop that
turns every correction into a rule. Explainable first, statistical second, and it
improves with use — no cloud model needed."

---

## How these four tell ONE story

- Transfer matching = you model money correctly (typed events, not raw debits).
- Subscription mining = you find signal in noise (robust statistics).
- Offline sync = you handle distributed state (conflicts, clocks, idempotency).
- Learning categorizer = you build a system that improves (feedback loop).

Together they show: data modeling, algorithms, distributed systems, and a feedback
loop. That is a full-stack engineer's story, not a CRUD tutorial.

---

## Suggested build order for depth

1. Typed transactions + transfer matching (the signature feature).
2. Learning categorizer (rules -> stats -> ask).
3. Subscription detection (background job).
4. Offline-first sync (when the backend lands).

Ship #1 first: it is the most unique and the best interview story.
