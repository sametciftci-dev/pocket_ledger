# Architecture decisions

Short records of the decisions behind Pocket Ledger: the context, what was
decided, and what it costs. New decisions are added at the end; a replaced
decision stays, marked as superseded.

## ADR-001: Feature-first Clean Architecture in one package

**Context.** The app has five areas (accounts, transactions, budget,
insights, settings) and an overview that combines them. Each needs local
storage, sync and UI. Code must be easy to navigate and to test in layers.

**Decision.** Folders by feature first (`lib/features/<feature>/`), each
with `data/`, `domain/` and `presentation/`. Code shared by features lives
in `lib/core/`. The overview has only a presentation layer, because it reads
other features' repositories. Everything is one Dart package; no melos.

**Consequences.**
- A feature can be read top to bottom in one folder.
- Layer rules (the domain imports neither Flutter nor data code) are kept by
  review and tests, not by package boundaries. Splitting into packages with
  melos would enforce them, but for one app with one team it adds
  versioning and tooling work with little return. It is a later option if
  the domain is ever shared, for example with a widget extension.

## ADR-002: flutter_bloc, Bloc for flows and Cubit for simple state

**Context.** The spec asks for flutter_bloc with the repository pattern.

**Decision.** Use `Bloc` where events matter on their own: the transaction
list with filters and search (debouncing, restartable loads), the
transaction form, sync status. Use `Cubit` where state is set directly:
theme, language, app lock. Blocs get repositories through their
constructors and never call the service locator.

**Consequences.** Event transformers (debounce, `restartable`) are
available where they help, and simple state does not pay for event
classes. Both are tested with `bloc_test`.

## ADR-003: get_it wired by hand, no injectable

**Context.** The spec allows get_it with injectable, or a simpler approach
with reasons.

**Decision.** Plain get_it. One function, `configureDependencies` in
`lib/core/di/injection.dart`, registers everything in order. Only the
composition root (that file, `main` and tests) reads `getIt`; widgets get
blocs through `BlocProvider`, blocs get repositories through constructors.

**Consequences.**
- About 25 registrations do not justify a code generation step,
  annotations on every class and a generated file to review.
- The whole object graph can be read, and explained, in one place.
- Registrations are written by hand, so a missing one fails at runtime, not
  at build time. The widget tests that start the app catch this.

## ADR-004: go_router with a stateful shell

**Context.** Four tabs (Overview, Transactions, Budget, Insights) and two
screens that open above them (Accounts, Settings). The web demo needs URLs.

**Decision.** go_router with `StatefulShellRoute.indexedStack`: each tab
keeps its own stack and scroll position. Accounts and Settings are routes
on the root navigator, so they cover the tab bar. Paths live in `Routes`.
Below 840 dp wide the shell shows a bottom `NavigationBar`, above it a
`NavigationRail`.

**Consequences.** Deep links and browser back work on the web. The web
build uses hash URLs (`/#/budget`), which work on GitHub Pages without
server rewrites.

## ADR-005: Design tokens and an explicit colour scheme

**Context.** The app should look polished and consistent, in light and
dark mode, and meet WCAG AA contrast.

**Decision.** `lib/core/design_system/` holds the tokens (spacing on a 4 dp
grid, radii, sizes, motion), one `Palette` with every colour, a type scale,
and `LedgerTheme`, which builds both `ThemeData`s. The `ColorScheme` is
written out role by role instead of generated from a seed colour. Finance
roles that Material has no slot for (income, expense, warning, chart
colours) are a `ThemeExtension`, `LedgerColors`. Amounts use tabular
figures.

**Consequences.**
- Every foreground and background pair is a known value, so a unit test
  checks all of them against WCAG AA (4.5:1 for text, 3:1 for borders and
  chart colours). The test already caught two chart colours below 3:1,
  which led to separate chart palettes for light and dark surfaces.
- Changing the brand means editing `Palette` and rerunning the test.
- Writing the scheme by hand means new Material roles must be filled in
  when Flutter adds them.

## ADR-006: material_ui package instead of `package:flutter/material.dart`

**Context.** Since Flutter 3.47 the Material library in the SDK is
deprecated in favour of the `material_ui` and `cupertino_ui` packages.

**Decision.** Import `package:material_ui/material_ui.dart` everywhere,
and take `GlobalCupertinoLocalizations` from `cupertino_ui`. The minimum
Flutter version is 3.50.

**Consequences.** No deprecation warnings, and `flutter analyze
--fatal-infos` can stay strict. The generated localization file still uses
the old imports, so it is excluded from analysis.

## ADR-007: Demo mode when no backend is configured

**Context.** The app must work fully offline and without any Supabase key,
and the public web demo must not need a backend.

**Decision.** `AppConfig` reads `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` from
`--dart-define` (or `--dart-define-from-file=.env`). If either is empty the
app runs in demo mode: local data only, sync off, and a banner saying so.
The repository holds only `.env.example`; `.env` is ignored by git.

**Consequences.** Anyone can clone and run the app, and CI and the web
demo need no secrets. The publishable key (called the anon key before
Supabase's 2025 API keys; a legacy anon key works in its place) is a
public client key; data is
protected by row-level security (stage 4), and the `service_role` key is
never used in the app.

*Amended in stage 4:* the variable was `SUPABASE_ANON_KEY`; it was renamed
when `supabase_flutter` deprecated `anonKey` for `publishableKey`.

## ADR-008: Database encryption is optional, not in the first version

**Context.** Financial data is sensitive. SQLCipher (through
`sqlcipher_flutter_libs`) can encrypt the Drift database, with the key in
the platform keystore via flutter_secure_storage.

**Decision.** Not in the first version; documented as an option.

**Reasons.**
- iOS and Android already encrypt app storage at rest (iOS Data
  Protection, Android file-based encryption), and the app adds a biometric
  lock (stage 5).
- SQLCipher adds a native dependency, a larger binary and some query cost.
  The web build runs SQLite as WASM, so it would need its own encrypting
  build and key handling in the browser.
- Losing the key (for example after a restore to a new device) makes the
  local database unreadable. With sync that is recoverable, but in demo
  mode it would lose data.

**What would change the decision.** A requirement to protect data on
rooted or jailbroken devices, on unencrypted backups, or a compliance rule.
The change would be contained in the database setup in the data layer.

## ADR-009: Drift (SQLite) as the source of truth

**Context.** The app must work fully offline on iOS, Android and the web,
with queries such as sums per month and category.

**Decision.** Drift on SQLite. The UI reads only from the local database,
through repository streams (`watch...`), and every write goes there first;
sync (stage 4) copies changes to and from Supabase in the background. On
the web, SQLite runs as WebAssembly in a worker (`web/sqlite3.wasm`,
`web/drift_worker.js`). Tests use an in-memory database.

All tables are declared in `lib/core/database/tables.dart`, not in the
features: the schema, its migrations and sync deal with all tables
together. Tables have no foreign keys, because during sync a transaction
can arrive before its account; repositories check references on save.
A schema snapshot is kept in `drift_schemas/` so later versions get
generated migration tests.

**Consequences.** Typed queries, reactive streams and the same SQL on
every platform. Generated code (`app_database.g.dart`) is committed so the
project builds without running build_runner.

**Web storage falls back instead of failing.** Drift picks the best
browser storage (OPFS or IndexedDB through a shared worker), but a browser
can report a feature and still block it: in one embedded browser, shared
workers could not fetch `sqlite3.wasm`, and the demo stayed blank.
`connection_web.dart` therefore tries each available storage in order,
checking it with a throwaway database first, and ends with an in-memory
database. An existing database keeps its storage, so no data is left
behind. The chosen storage is logged.

**Web files must match the packages.** `web/sqlite3.wasm` must come from the
same release as the `sqlite3` Dart package in `pubspec.lock` (now 3.9.3,
from the `sqlite3-3.9.3` release of simolus3/sqlite3.dart), and
`web/drift_worker.js` from the same `drift` version (now 2.35.4). A
mismatch builds fine and fails only in the browser. `web/web_assets.json`
records each file's package version, source and SHA-256, and
`tool/check_web_assets.dart` checks them against `pubspec.lock` in CI.
Upgrading either package means replacing the file and updating the
manifest in the same commit.

## ADR-010: Money as integer minor units; one currency per account

**Context.** Amounts must add up exactly, and accounts can be in different
currencies.

**Decision.**
- `Money` holds an `int` of minor units (cents) and a `Currency`; never a
  `double`. Combining two currencies throws, because it is a bug.
- A transaction is always in its account's currency; the repository
  rejects anything else. Paying abroad with a euro card is entered in
  euros, as the bank charges it. A separate travel account can hold
  dollars.
- Sums over several currencies are collected in a `MoneyBag` (amount per
  currency) and converted once, with the day's rates, when shown in the
  main currency. Conversion rounds half away from zero to the minor unit.

**Consequences.** Totals are exact per currency; a converted total is
labelled as approximate by the UI. Transfers between accounts and
per-transaction currencies are out of scope for this version.

## ADR-011: Calendar dates, not timestamps, for transactions

**Context.** A purchase on 5 December should stay on 5 December when the
phone changes time zone, and budgets are per calendar month.

**Decision.** Transactions store the local calendar date as an integer
`yyyymmdd` (`LocalDate`); budgets store the month as `yyyymm`
(`YearMonth`). Technical timestamps (`created_at`, `updated_at`,
`deleted_at`) are UTC milliseconds.

**Consequences.** Month and day filters are integer ranges that use an
index. The time of day of a purchase is not recorded.

## ADR-012: Result and Failure instead of exceptions at layer boundaries

**Context.** The UI must show meaningful errors, and blocs should not need
`try`/`catch` around every call.

**Decision.** Repository writes and one-off reads return a sealed
`Result<T>`: `Ok(value)` or `Err(failure)`. `Failure` is a sealed hierarchy:
`ValidationFailure` (with a `ValidationIssue`), `NotFoundFailure`,
`StorageFailure`, `NetworkFailure`. Database exceptions are caught at the
repository boundary (`AppDatabase.guard`). Programming errors, such as
mixing currencies, still throw. Streams do not wrap values in `Result`.

**Consequences.** `switch` over `Result` and `Failure` is checked for
completeness by the compiler, so a new failure kind shows every place that
must handle it. The presentation layer maps each failure to a translated
message (stage 3).

## ADR-013: The outbox is written in the same transaction as the record

**Context.** Offline changes must reach the server later, and no change
may be lost if the app is killed.

**Decision.** Every repository write updates the record and inserts its
`(entity, record_id)` into the `outbox` table inside one database
transaction. The outbox has one row per record, not per change: saving a
record three times offline sends its latest state once. Deletes are soft
(`deleted_at` set), so they sync like any other change. The sync engine
(stage 4) reads the outbox, pushes the rows and removes the entries.

**Consequences.** Either both the change and its outbox entry are saved,
or neither. Tombstones stay in the table; they are small and could be
purged after sync if needed.

## ADR-014: Budget limit ids derived from category and month

**Context.** Two devices offline could both set a limit for Groceries in
December. With random ids, sync would create two rows for the same thing.

**Decision.** A budget limit's id is a UUID v5 of
`budget:<category id>:<yyyymm>`. Both devices write the same record, and
last-writer-wins keeps the newer value.

**Consequences.** No duplicate limits and no unique index that sync could
violate. Removing and setting a limit again revives the same record.

## ADR-015: Exchange rates from Frankfurter, cached for 12 hours

**Context.** Converting needs rates; the spec asks for a free service
without a key, with caching.

**Decision.** The Frankfurter API (European Central Bank reference rates,
published once per working day). The app fetches all supported currencies
against the euro in one request and converts between any two through the
euro. Rates are cached in the database and reused for 12 hours. If a
refresh fails, cached rates are returned marked stale, and the UI shows
their date; with no cache the result is a `NetworkFailure`. Supported
currencies are those the ECB publishes: EUR, USD, GBP, CHF, TRY, PLN, SEK
and JPY.

**Consequences.** Works offline after the first start with a connection.
Rates are daily reference rates, not the rate a bank charged; the UI says
so.

## ADR-016: Blocs are created through a BlocFactory

**Context.** Pages create their blocs, and ADR-003 keeps `getIt` out of
widgets. Blocs need repositories, the id generator, the clock, and some
need the locale or the main currency.

**Decision.** One `BlocFactory` (`lib/core/di/bloc_factory.dart`) with a
method per bloc. It is registered in get_it, passed to `PocketLedgerApp`
and provided to the tree; a page calls
`context.read<BlocFactory>().budget(currency)` in its `BlocProvider`.
Screens that combine several queries use `combineLatest` and build one
state from the latest values.

**Consequences.** Widgets depend on one plain object. Widget tests build
the factory around an in-memory database, a fake clock and fake rates, and
run the real app. Adding a bloc means adding a method to the factory.

## ADR-017: Golden tests on macOS only, with real fonts and a tolerance

**Context.** Golden images catch layout and theme regressions that widget
tests do not see. By default Flutter tests draw text in a box font, and
real fonts render differently on Linux and macOS.

**Decision.** The golden tests load the app's fonts from the font manifest
(Inter and the Material icons) and compare with a tolerance of 0.5% of the
pixels. They are tagged `golden`; CI runs them in a macOS job and runs all
other tests with coverage on Linux. Other widget tests keep the box font,
so they do not depend on font metrics. The images cover the four tabs in
light and dark, English and German, plus the overview at 2x.

**Consequences.** The images show what users see, and a failure uploads
the differences as a CI artifact. Images must be updated on a Mac
(`flutter test --tags golden --update-goldens`). A change below 0.5% of
the pixels, such as one wrong character, can pass; the widget tests check
the text itself.

## ADR-018: One-off reads use get(), not watch().first

**Context.** Widget tests run in a fake-async zone. Drift finishes part of
its stream work outside that zone, so `watch().first` could wait forever
in a widget test, and waiting for a stream subscription's cancel could
block a month switch.

**Decision.** Repositories offer one-off reads (`getAccounts()`,
`getCategories()`, `getById`) for code that needs a value once, such as
the transaction editor and the demo seeder. Streams are only listened to.
Cubits cancel the old subscription without awaiting it before watching a
new month; a cancelled subscription delivers no more events. The test
helpers close the database inside the test while frames are pumped, and
`settleData()` gives Drift one real event-loop turn when a cached stream is
reused.

**Consequences.** Widget tests run the real repositories on SQLite and stay
deterministic. The repository interfaces have a few more methods.

## ADR-019: Sync protocol: server sequence, last writer wins, pull before push

**Context.** Several devices edit the same ledger, often offline. The
protocol has to be simple enough to explain and test, lose nothing
silently, and work with plain PostgREST requests (no custom server code).

**Decision.**

- **Change feed.** Every server table has a `seq` column, set from one
  shared Postgres sequence by a `BEFORE INSERT OR UPDATE` trigger. A device
  keeps the highest `seq` it has seen per table and pulls
  `seq > last ORDER BY seq LIMIT 200` until a page is short. Client
  clocks play no part in finding changes.
- **Last writer wins, on the server.** The same trigger skips an update
  whose `updated_at` is older than the stored row's (it returns `NULL`),
  so a device that comes back online late cannot overwrite a newer
  change. Pushes are idempotent upserts by id.
- **Pull, then push.** A run pulls every table first. If a newer remote
  version arrives for a record that still has a local change in the
  outbox, the local version lost: both versions go into the `sync_conflicts`
  table as JSON and the outbox entry is removed. Pushing first would let
  the server drop the older change without a trace.
- **Outbox removal.** After a successful batch, an entry is removed only
  if the record's `updated_at` still equals what was sent. A save during
  the push re-queues the record, and the newer state goes out next run.
- **Failures.** A network error or an invalid session stops the run; the
  outbox keeps everything. A batch the server rejects (a constraint, for
  example) is retried after 5 s × 2ⁿ, capped at one hour, with ±20%
  jitter so devices do not retry in step, and does not hold up other
  tables. `last_synced_at` is only set by a run with nothing rejected.
- **No deletes on the server.** Deletes are tombstones (`deleted_at`), as
  locally (ADR-013); the role has no `DELETE` privilege.

**Consequences.** The whole protocol is two queries per table and one
trigger, and both sides are tested with the same rules (an in-memory
fake server in Dart, the real trigger on Postgres). Known gaps, accepted
because each write is one short single-statement transaction:

- A transaction that takes a `seq` and commits after a later `seq` is
  already visible could be skipped by a device that pulled in between.
  The window is a few milliseconds; the row comes back on its next
  change.
- A newer write from another device that lands between our pull and our
  push is kept by the server (the trigger skips our older push), but our
  device does not log a conflict for it; the next pull brings the newer
  version.
- Last writer wins compares device clocks (`updated_at`). A device with a
  clock far off wins or loses against the real order.

Supabase Realtime, a vector-clock or CRDT design, and per-field merging
were left out as more machinery than a personal ledger needs.

## ADR-020: Email and password sign-in with Supabase Auth

**Context.** Sync needs an account. The app has no web server of its own,
and the sign-in has to work on iOS, Android and the web.

**Decision.** Supabase Auth with email and password, behind an
`AuthRepository` interface. The session is restored by `supabase_flutter`
at start, so `currentUser` is known without a request. Auth errors are
mapped from GoTrue's error codes to an `AuthFailureReason` and shown in
the user's language. A sign-up that needs email confirmation returns
`confirmationSent`; the user follows the link, then signs in. The
publishable (anon) key is the only key in the app; row-level security
limits each user to rows with `user_id = auth.uid()`.

**Consequences.** No deep links or OAuth redirect configuration per
platform. Social sign-in, magic links and password reset can be added
behind the same interface later. Password reset is not in the app yet.

## ADR-021: Demo data never syncs

**Context.** The demo seeds six months of sample data. If the same
database were later used with sync, the sample data would be pushed into
a real account, because every seeded record has an outbox entry.

**Decision.** Two separate guards:

1. Demo mode and sync use different local databases
   (`AppConfig.databaseName`: `pocket_ledger` and `pocket_ledger_sync`).
   A device or browser that ran the demo starts with an empty database
   when sync is configured.
2. The demo seeder clears the outbox after seeding, so even its own
   database has nothing queued. Demo mode registers no sync engine at all.

**Consequences.** Sample data cannot reach a server through either path.
Switching a build between demo and sync mode does not move data between
them, which is the point.

## ADR-022: Local data belongs to one user; sign-out removes it

**Context.** Data entered before signing in should not be lost, and one
user's data must never be pushed into another user's account on a shared
device.

**Decision.** The `sync_state` table stores the owner's user id. On
sign-in, `SyncEngine.prepareFor(userId)` adopts data that has no owner
(entered before any sign-in) and pushes it with everything else; if the
data belongs to someone else, it is removed first. Signing out waits for
a running sync, signs out, then removes all synced records, the outbox,
the conflict log and the sync state. The confirmation dialog says how many
changes have not been sent yet.

**Consequences.** The next user starts clean, and the previous user's data
comes back from the server when they sign in again. With unsent changes the
dialog offers "Sync first": the app syncs and signs out only if nothing is
left to send; otherwise it stays signed in and says so. "Sign out anyway"
drops the unsent changes.

## ADR-023: The migration is tested on Postgres with PGlite

**Context.** Row-level security and the trigger carry the server's rules.
A mistake there leaks data or loses writes, and Dart tests with a fake
server cannot catch it. The Supabase CLI's local stack needs Docker, which
is slow to start in CI and not installed on the development machine.

**Decision.** `supabase/tests/rls_test.mjs` runs the migrations on PGlite,
which is real Postgres compiled to WebAssembly and run in Node. A small
stand-in creates Supabase's roles (`anon`, `authenticated`), `auth.users`
and `auth.uid()` (read from `request.jwt.claim.sub`, as Supabase does).
The tests switch role and user per statement and check that each user sees
and writes only their own rows, that `anon` sees nothing, that ownership
cannot change, that deletes are refused, that an older update is skipped
and a newer one gets a new `seq`, and the column constraints. A CI job
runs them on every push.

**Consequences.** The server rules run in about a second without Docker.
The stand-in is not Supabase itself: the real auth service and PostgREST
are not involved, so the adapter tests cover the HTTP side separately.

## ADR-024: Settings live in shared preferences, not the database

**Context.** Stage 5 adds four settings: main currency, language, theme and
the app lock. The database belongs to the signed-in user and is wiped on
sign-out (ADR-022), and demo mode uses its own database (ADR-021).

**Decision.** Settings are device preferences, stored with
`SharedPreferencesAsync` behind a `SettingsRepository` interface. They are
loaded before `runApp`, so the first frame already has the right theme and
language. Unknown stored values fall back to the defaults. They do not
sync.

**Consequences.** Signing out or switching between demo and sync mode
keeps the device's settings, which matches what users expect from a
language or theme. The main currency does not follow the user to another
device; with one setting that is a small cost, and syncing it would need a
settings table with its own conflict rule.

## ADR-025: The sync session is kept in the Keychain and Keystore

**Context.** `supabase_flutter` keeps the session (access and refresh
token) in plain shared preferences by default. A refresh token lets anyone
who copies it act as the user until it is revoked.

**Decision.** On iOS and Android the session and the PKCE code verifier go
through `flutter_secure_storage` (`SecureSessionStorage`,
`SecurePkceStorage`). On iOS the item is readable after the first unlock
and is not migrated to another device
(`first_unlock_this_device`), so a background sync can still read it but a
backup cannot carry it. The web keeps Supabase's default `localStorage`:
browsers have no equivalent store, and `flutter_secure_storage`'s web
version only encrypts with a key kept next to the data.

**Consequences.** The token is protected by the device's hardware-backed
store on mobile. On the web the session is as safe as the browser profile;
the README says so. The local database is not encrypted (ADR-008); the
data on the device is protected by the device passcode and, optionally, the
app lock.

## ADR-026: App lock: device authentication, 30 s grace, a cover when inactive

**Context.** A finance app should be able to hide its data from someone
holding an unlocked phone, without forcing a separate PIN.

**Decision.** An optional lock in Settings uses `local_auth` with
biometrics, with the device passcode as fallback (the plugin default).
`AppLockCubit` holds the rules; `AppLockGate` wraps the whole router.

- The app starts locked when the lock is on, and locks again after it was
  in the background for 30 seconds or longer. A quick switch to another
  app does not ask again.
- While the app is inactive (app switcher, control centre) a cover
  replaces the content, so the system snapshot shows no amounts.
- The system prompt itself makes the app inactive, so lifecycle changes
  are ignored while it shows; otherwise every prompt would re-lock.
- Turning the lock on needs a successful authentication, so nobody turns
  it on without being able to turn it off. Turning it off needs none.
- If the device has no passcode any more (`unavailable`), the app unlocks
  and turns the setting off rather than locking the user out of their own
  data.
- Under the lock screen the app is excluded from semantics, focus and
  pointer input, so a screen reader or keyboard cannot reach it.
- The lock is not offered on the web, which has no device authentication.

**Consequences.** The lock depends on the device's own security, which is
stronger than an app PIN and needs nothing to be stored. It is a privacy
screen, not encryption: the data on disk is unchanged (ADR-008).

## ADR-027: Android uses FlutterFragmentActivity and an AppCompat theme

**Context.** `local_auth` shows the biometric prompt through AndroidX
`BiometricPrompt`, which needs a `FragmentActivity` and an AppCompat theme.

**Decision.** `MainActivity` extends `FlutterFragmentActivity`, the launch
and normal themes are `Theme.AppCompat.*.NoActionBar` (day and night), and
`androidx.appcompat` is a direct dependency. The manifest declares
`USE_BIOMETRIC`.

**Consequences.** A one-time platform change; the debug and release APKs
build in CI.

## ADR-028: At large text sizes rows reflow instead of truncating amounts

**Context.** The stage 5 audit ran every tab with data at 200% text on a
320 dp wide screen. Rows that put a label and an amount side by side
overflowed: the amount alone was wider than the row.

**Decision.** Two shared widgets decide by the text scale. From 150%,
`AmountTile` moves the amount from the trailing slot of a list tile to
under the subtitle, and `SideBySide` stacks a label and a value. A card
header's action takes at most half of the row and wraps. Amounts are never
shortened with an ellipsis, since a cut-off number is worse than a longer
row.

**Consequences.** Rows get taller at large text sizes, as the platform
guidelines expect. Layout at normal sizes is unchanged, and the golden
images did not move. A test with sample data covers every tab in all three
languages at 200%.

## ADR-029: One integration test on real platform storage, run on the web in CI

**Context.** Widget tests run on an in-memory database in the Dart VM.
They cannot show that the app works with the platform's own storage:
SQLite as WebAssembly with browser storage on the web, a file on iOS and
Android, and the real shared preferences. A device or emulator in CI is
slow and, for iOS, depends on scarce macOS runners.

**Decision.** `integration_test/app_test.dart` starts the app as `main`
does, on a separate database name: demo data, adding an expense, switching
the language, quitting, and starting again from what was stored. Only the
exchange rate server is replaced. CI runs it in headless Chrome with
`flutter drive` and the chromedriver the Ubuntu runner already has. On a
simulator or device it runs with `flutter test integration_test`.

**Consequences.** The web path, which the demo uses, is checked on every
push in a few minutes. iOS and Android are checked by running the same
test on a simulator or device before a release; CI does not do that.

## ADR-030: Store releases are made by hand with fastlane; CI never holds store credentials

**Context.** Publishing needs an Android upload key, a Play Console
service account and an App Store Connect API key. Anyone who can change a
workflow can read the secrets it uses.

**Decision.** `fastlane/Fastfile` has lanes to build signed store builds
and upload them to the Play internal track (as a draft) and to
TestFlight. They run on the publishing machine, with credentials read from
files outside the repository and from environment variables. The Android
release signing config reads `android/key.properties`, which git ignores;
without it, release builds fall back to the debug key, so CI and local
release builds keep working. Store builds stop if `.env` with the Supabase
project is missing, so the offline demo cannot be uploaded by mistake.

**Consequences.** No store secret is in GitHub. Releasing takes a person
at a machine, which fits a portfolio app. Automating it later means adding
the secrets to a protected GitHub environment and calling the same lanes.

## ADR-031: The app icon is drawn in code

**Context.** The app still had Flutter's default icon. The icon is needed
in about thirty sizes for iOS, Android (legacy and adaptive) and the web.

**Decision.** `tool/app_icon/app_icon_test.dart` draws the icon with
Flutter's canvas (a pocket with three ledger lines on the brand blue) and
writes every size, reading the iOS sizes from the asset catalogue. iOS
icons are re-encoded without an alpha channel, as the App Store requires.
It runs on demand, not with the tests.

**Consequences.** The icon can be changed and regenerated without a design
tool or an icon generator package. It is deliberately simple; a designer's
icon would replace the drawing code, not the pipeline.

