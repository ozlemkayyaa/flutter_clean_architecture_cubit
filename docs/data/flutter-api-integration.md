---
name: flutter-api-integration
description: >-
  Bind a Flutter feature to a real backend, or re-sync it after the API
  changed: triage the swagger / API doc against what the screen needs, write
  tolerant DTOs, map backend error codes to localized copy, handle pagination,
  dates, money and enums safely, retire the mock in the same change, and record
  what the backend still owes. Use when asked to "backend'e bağla", "bu ekranı
  gerçek API'ye geçir", "swagger değişmiş, kontrol et", "connect this screen to
  the API", when a new endpoint arrives, when a live response does not match the
  model, or when writing a message to the backend developer about gaps.
  Companion to flutter-clean-architecture (layer shapes) and flutter-testing.
---

# Flutter API Integration — binding a screen to a real backend

Binding is translation work: the screen already exists, the API already exists,
and the job is an honest mapping between them. Three failure modes cause most of
the later bugs, so guard against them from the start:

1. **Trusting the document over the wire.** Swagger says `number`, production
   sends `"12"`. Swagger shows a flat array, production wraps it in a page.
2. **Papering over a gap.** A field the screen needs is missing, so a default
   or a guess goes in. The screen then shows a wrong value with full confidence.
3. **Leaving the mock behind.** The real path works, the fake one still ships,
   and someone wires a new screen to it six weeks later.

The project's `CLAUDE.md` and existing data layer outrank this document.

---

## Step 0 — Sources of truth, in order

1. **Live responses** (debug network log, a captured body) for shape.
2. **The API document** (swagger / OpenAPI / a guide from the backend) for
   intent, required fields, error codes.
3. **The backend developer** for anything the two above disagree on.

Find the project's bookkeeping before starting: an endpoint coverage document,
a backend findings / gaps log, an error code catalog, path constants. Update
them as part of the work, not afterwards. Downloaded swagger files and captured
responses are working material: keep them out of the repository.

---

## 1) Triage before code

Produce a short mapping table and show it before editing:

| Screen element | Endpoint · field | Status |
|---|---|---|
| Card title | `GET /boards` · `boardName` | maps |
| Cover image | `GET /boards` · `coverImageUrl` | maps, nullable |
| Collaborator avatars | none | **gap**: not in list response |
| "Leave board" | `DELETE /boards/{id}/collaborators/me` | maps |

Each row ends in exactly one of: **maps**, **maps with transformation** (say
which), **gap** (backend must add), **unused** (API has it, design does not).

Rules for this step:

- **Binding is not a redesign.** Do not move, restyle, reword or remove UI
  while wiring data. A design element with no data behind it is reported, and
  the owner decides whether it hides, waits or changes.
- Never invent an endpoint, a field or an enum value. Unknown means ask.
- Note every place where the screen would need N extra requests to draw a list
  (per-item detail calls). That is a backend request, not something to build
  around quietly.

---

## 2) Data layer, bottom up

Follow `flutter-clean-architecture` for the shapes. Integration-specific rules:

### Paths
One place for endpoint paths, grouped like the API document
(`UserApi.boards.byId(id)`). No path literals in datasources. Path parameters
are interpolated only from typed ids; free text goes in query parameters and is
never concatenated into the path.

### DTOs read the wire defensively
A parse failure in one field must not blank a screen.

```dart
factory BoardResponseModel.fromMap(Map<String, dynamic> map) => BoardResponseModel(
  id: ApiValue.requiredInt(map, 'id', BoardResponseModel),   // num or numeric text; logs once if absent
  boardName: map['boardName'] as String? ?? '',
  isPrivate: map['isPrivate'] == true,
  createdAt: DateTime.tryParse(map['createdAt'] as String? ?? ''),
  contentCount: ApiValue.intOf(map['contentCount']),          // nullable stays nullable
  status: ApiBoardStatus.fromValue(map['status'] as String?), // unknown → null
  items: ApiValue.listOf(map['items'], BoardItemModel.fromMap), // one bad item is skipped and reported
);
```

- No bare `as int`, `as String`, `as Map` or `DateTime.parse` on wire data.
  Numbers go through a reader that accepts `num` and numeric text.
- **A required identifier that is missing is reported**, once per field, to the
  crash reporter. It does not throw and does not pass silently.
- **Lists parse item by item, nested ones too.** One malformed element is
  skipped and reported; the page still renders. A plain
  `.map(X.fromMap).toList()` inside a model re-introduces the failure one level
  down: the bad child fails the parent.
- **Absent is not zero.** A missing amount, price, fee or count stays `null`
  and the UI shows "unknown" or disables the action. `?? 0` on money turns
  "we do not know the fee" into "free".
- **Unknown enum value → `null` or an explicit `unknown` case.** Never fall
  back to a real case: a new backend status silently shown as `pending` is a
  wrong answer.
- A DTO mirrors one backend schema. Two schemas that look alike today get two
  DTOs; merging them couples the app to a coincidence. Presentation models are
  where shapes are unified.

### Envelopes and pages
- Unwrap the response envelope in one helper (`ApiEnvelope.objectOf/listOf`).
- Pagination has one model per style (page/limit, cursor). When the document
  shows a bare array but the endpoint accepts `page`/`limit`, accept both
  shapes (`PaginatedModel.fromListOrPage`) and derive `hasNextPage` from the
  received count.
- First page renders immediately; further pages load on scroll. Do not collect
  every page before first paint. Where a tab is filtered on the client, keep
  requesting pages until the visible selection fills or the list ends. Where a
  flow needs the full list (search, a picker), load the remainder at that
  moment, behind the blocking loader, once per session.
- After a delete inside a paged list, re-read the last loaded page so the item
  that slid forward is not skipped.

### Dates and money
- **Calendar days are not instants.** A date-only field is sent as `yyyy-MM-dd`
  built from the local year/month/day, and read back without timezone
  conversion. `DateTime(y, m, d).toUtc()` shifts the day east of Greenwich.
- Instants are parsed as UTC and converted with `toLocal()` at display time.
- Night and day counts are computed on UTC dates, so a DST change cannot lose
  a day.
- Amounts are shown with the currency's own decimals and are never rounded
  before a payment. Arithmetic on money happens on the backend; the app
  displays what it was given.
- Deadlines ("pay within 15 minutes") come from the server's timestamp, not
  the device clock.

### Writes
- A create endpoint that must not duplicate needs an idempotency key or a
  client-generated id, reused on retry of the same attempt and regenerated
  after a definite rejection. If the backend does not offer one, the screen
  lock is the only guard: say so in the gaps log.
- A body with more than a field or two is a request model with `toMap()`
  (`HotelBookingCreateModel` here), covered by a `toMap` test, not a map
  literal assembled in the datasource. A single field or flag
  (`{'isPrivate': true}`) may stay inline.
- Multipart bodies cannot be replayed after the first send. A retry or a
  token-refresh replay must rebuild the form data from its source.
- Know each PATCH's semantics before sending: partial merge or full
  replacement, and how a list or optional field is cleared.
- Headers describing the device send what the backend can use: a timezone
  header carries the IANA name (`Asia/Dubai`), not `DateTime.timeZoneName`
  ("+04", "GST").
- Toggle actions (like, save, follow) use idempotent endpoints and update the
  UI optimistically with rollback on failure.

### Errors
- The backend's machine code travels untouched: `ApiErrorModel.errorCode` →
  `Result.errorCode`. One enum (`ApiErrorCode`) catalogs the known codes.
- **User-visible text is derived from the code and the app's localized
  strings, never from the backend's `message`.** The raw message is for logs.
- A new code met in the wild is added to the catalog with its meaning; a code
  the UI needs a specific message for gets one, the rest fall to a generic
  localized message.
- Distinguish "failed" from "empty": a failed load sets an error state with
  retry, it does not render the empty state.

---

## 3) Presentation side

- The cubit switches from the mock repository to the real one. Its public
  surface and the view stay as they are unless triage found a real mismatch.
- Presentation models are built from DTOs in one place (a factory on the
  presentation model or a getter on the DTO), not field by field inside the
  cubit.
- Load goes through `load()` / `beginX()`, never the constructor. Failures on
  load land in state; failures on user actions are returned to the view mixin.
- Realtime: if the backend pushes changes (socket, push), the repository
  exposes a stream and cubits subscribe; reconnect triggers a silent refresh of
  what is on screen.

---

## 4) Retire the mock in the same change

When a cubit moves onto its real repository, delete in that same change:

- the mock datasource and mock repository,
- models only they used,
- their dependency-injection registrations,
- their tests and fakes,
- strings and assets only the mock flow showed,

then search for the old names and confirm nothing is left. Never add a new
mock to keep a screen alive; a screen whose endpoint does not exist yet is
hidden or shows a real "not available" state. A flow that fakes success
(`Future.delayed` then `true`) is worse than a missing feature.

Where a mock must stay by the owner's decision, record it in the project's
tracker with the reason, and do not let new code depend on it.

---

## 5) Verify

- Analyzer clean; code generation rerun if routes or adapters changed.
- A parse test from a real response fixture for each new DTO, plus the hostile
  cases from section 2 (see `flutter-testing`).
- Cubit tests against the shared fake repository: success, failure with an
  error code, paging.
- State plainly what was **not** verified: anything needing a device, a
  payment sandbox, a second account, or a backend state you could not create.
- Do not probe authentication, OTP or payment endpoints with invented data to
  "see what happens". Rate limits and IP blocks are shared by the whole team.

---

## 6) Bookkeeping

Update, in the same change:

- **Coverage document**: each endpoint marked as bound / not needed / waiting,
  with the screen that uses it. Recount with a script rather than by eye.
- **Gaps log**: what the backend owes, grouped by feature, each item closed
  when it ships.
- **Decisions**: when the owner rules that something is out of scope or stays
  as it is, write it where the next audit will read it, so it is not raised
  again.

### Message to the backend developer

Filter against the API document first, so every item is a real gap. Then one
numbered item per gap:

```
1. `GET /boards` — collaborator avatars missing
   Example: board 42 has 3 collaborators; the list item carries only `contentCount`.
   → Request: `collaborators: [{accountId, avatarUrl}]` (first 3) on each list item.
```

Endpoint, what is missing, one concrete example, the exact ask. No general
complaints, no items the document already answers.

---

## 7) When the API changes under a bound feature

1. Diff the current document against the bound DTOs and datasources: new
   required fields, removed fields, renamed enum values, changed body shape,
   new error codes.
2. Sort findings into: app must change now (requests will fail or data is
   lost), app can adopt (new optional data), question for backend.
3. Fix the first group with tests; list the rest.
4. Re-check the endpoints the app marked "not needed": a changed flow can make
   one necessary.

## Self-check

- [ ] Mapping table produced; every gap reported, none guessed.
- [ ] No design change smuggled in with the binding.
- [ ] No bare casts on wire data; lists parse per item; absent amounts stay null; unknown enums do not masquerade.
- [ ] Date-only fields never pass through `toUtc()`.
- [ ] User-visible error text comes from the error code and localized strings.
- [ ] First page fast, more on scroll; failed load ≠ empty.
- [ ] Mock datasource, repository, models, registrations, tests removed; search for leftovers is empty.
- [ ] Coverage document and gaps log updated; unverified parts named.
