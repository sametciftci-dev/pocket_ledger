# Walkthrough

A guided tour of the code, layer by layer, written as each stage is built.
Read it next to the source; file links point to the places described.

Contents:

1. [Stage 1: startup, design system, navigation](#stage-1-startup-design-system-navigation)
2. [Stage 2: domain, Drift, repositories](#stage-2-domain-drift-repositories)
3. [Stage 3: screens, blocs, widget and golden tests](#stage-3-screens-blocs-widget-and-golden-tests)
4. [Stage 4: sync with Supabase](#stage-4-sync-with-supabase)
5. [Stage 5: settings, app lock, secure storage, accessibility](#stage-5-settings-app-lock-secure-storage-accessibility)
6. [Stage 6: integration test, releases, web demo](#stage-6-integration-test-releases-web-demo)

At the end: [what happens when a transaction is added](#what-happens-when-a-transaction-is-added)
and [interview questions](#interview-questions).

---

## Stage 1: startup, design system, navigation

### What happens at startup

1. [`main.dart`](lib/main.dart) makes sure the Flutter binding exists, then
   reads [`AppConfig.fromEnvironment()`](lib/core/config/app_config.dart).
   The values come from `--dart-define`; with none given, `isDemoMode` is
   true.
2. [`configureDependencies`](lib/core/di/injection.dart) registers objects
   in get_it, in order: config, clock, id generator, database, HTTP
   client, then the repositories (stage 2). In demo mode `main` then fills
   an empty database with sample data. Later stages add the sync engine
   here.
3. [`PocketLedgerApp`](lib/app.dart) builds a `MaterialApp.router` with the
   light and dark themes, the three locales and the router. It also puts the
   config into the widget tree with `RepositoryProvider`, so widgets read it
   with `context.read<AppConfig>()` instead of reaching into get_it.

`PocketLedgerApp` takes the config and, optionally, a router as
parameters. Tests use this to start the whole app with their own values.

### Navigation

[`createRouter`](lib/core/router/app_router.dart) builds a `GoRouter`:

- A `StatefulShellRoute.indexedStack` holds the four tabs. Each tab is a
  branch with its own navigator, so switching tabs keeps each tab's scroll
  position and pushed pages.
- `/accounts` and `/settings` are routes on the root navigator
  (`parentNavigatorKey: rootKey`), so they open over the tab bar with a back
  button.

[`AppShell`](lib/core/router/app_shell.dart) draws the frame. It measures
the screen: below 840 dp a bottom `NavigationBar`, above it a
`NavigationRail`. Tapping the current tab again calls `goBranch` with
`initialLocation: true`, which returns to the tab's first page, the usual
mobile behaviour.

### The design system

Everything visual comes from [`lib/core/design_system/`](lib/core/design_system/),
imported through one file, `design_system.dart`:

| File | Holds |
| --- | --- |
| `tokens.dart` | `Space` (4 dp grid), `Radii`, `Sizes` (48 dp minimum touch target, max content width, rail breakpoint), `Motion` |
| `palette.dart` | every colour value, including the chart palettes |
| `ledger_theme.dart` | the light and dark `ColorScheme`, role by role, and `ThemeData` with component themes |
| `ledger_colors.dart` | `LedgerColors`, a `ThemeExtension` for income, expense, warning, muted text and chart colours |
| `typography.dart` | the type scale and `.tabular` for amounts |
| `contrast.dart` | the WCAG contrast ratio formula |
| `components/` | shared widgets: `EmptyState`, `PageBody` |

Two rules keep it consistent:

- Widgets never use `Palette` directly. They ask the theme for a role
  (`Theme.of(context).colorScheme.primary`, `context.ledgerColors.expense`),
  so light and dark mode come for free.
- Amounts use tabular figures (`style.tabular`), so digits line up in lists.

Why write the colour scheme out instead of `ColorScheme.fromSeed`? Because
then every pair of text and background colours is known in advance, and
[`contrast_test.dart`](test/core/design_system/contrast_test.dart) can check
them all against WCAG AA. That test found two chart colours below 3:1 on
the first run; the fix was one chart palette for light surfaces and a
lighter one for dark.

### Localization

Strings live in [`lib/l10n/`](lib/l10n/) as ARB files for English, German
and Turkish. `flutter gen-l10n` (run automatically because
`generate: true` is set in `pubspec.yaml`) turns them into
`AppLocalizations`. Widgets read `AppLocalizations.of(context).navBudget`.

`supportedLocales` in `app.dart` lists English first on purpose: when the
device language is not supported, Flutter picks the first entry. A test
makes sure the list matches the ARB files.

### Accessibility so far

- Text sizes are never clamped, so the system text size setting applies.
  A widget test lays out every tab at 200% on a 320 dp wide screen in all
  three languages and fails on any overflow.
- Flutter's accessibility guidelines are checked in tests: tap targets of
  at least 48 dp (Android) and 44 pt (iOS), a label on every tappable
  element, and text contrast in the rendered app, in both themes.
- Decorative icons are wrapped in `ExcludeSemantics`, so screen readers
  read the title once instead of "icon, title".

### Tests and CI

`test/` mirrors `lib/`. [`pump_app.dart`](test/helpers/pump_app.dart)
starts the whole app with a chosen screen size, locale, text scale and
light or dark mode.

[`tool/coverage.dart`](tool/coverage.dart) reads `coverage/lcov.info`,
leaves out generated files (`*.g.dart`, the l10n output), prints the least
covered files, writes the badge, and fails below the minimum. CI runs it
with `--min=85`.

The [CI workflow](.github/workflows/ci.yml) pins the Flutter version so
analyzer results and, later, golden images match between a laptop and CI.
The [web demo workflow](.github/workflows/pages.yml) builds with the
repository name as base href and deploys to GitHub Pages. It passes no
Supabase values, so the demo always runs in demo mode.

---

## Stage 2: domain, Drift, repositories

### The layers, using accounts as the example

```
features/accounts/
  domain/account.dart               Account, AccountBalance: plain Dart, no Flutter, no Drift
  domain/account_repository.dart    the interface the rest of the app uses
  data/drift_account_repository.dart  the implementation, on Drift
```

The domain says *what* (an account has a name, a type, a currency and an
opening balance; you can watch, save and delete accounts). The data layer
says *how* (which table, which SQL). Blocs in stage 3 depend only on
`AccountRepository`, so their tests can use a fake, and the storage could
change without touching them.

Categories, transactions and budgets follow the same pattern. Exchange
rates (`features/rates/`) have an HTTP client in the data layer as well.

### Shared building blocks in `core/`

| Folder | What and why |
| --- | --- |
| [`error/`](lib/core/error/) | `Result<T>` (`Ok` / `Err`) and the sealed `Failure` types. A `switch` over them must handle every case, checked by the compiler. |
| [`money/`](lib/core/money/) | `Currency` (ISO code and decimals), `Money` (integer minor units), `MoneyBag` (several currencies), `ExchangeRates` (conversion). |
| [`time/`](lib/core/time/) | `Clock` (so tests control "now"), `LocalDate` and `YearMonth`. |
| [`ids/`](lib/core/ids/) | Random UUIDs for new records, name-based UUIDs where devices must agree. |
| [`database/`](lib/core/database/) | Tables, `AppDatabase`, the outbox helper and the platform connection. |

Why `Money` is an integer: `0.1 + 0.2` is `0.30000000000000004` in
floating point. In cents it is `10 + 20 = 30`, exactly. A test shows both.

Why a `MoneyBag`: the Overview adds up accounts in euros and dollars. Adding
them directly is impossible without a rate, so sums stay per currency
(`{EUR: 1750, USD: 4000}`) until the screen converts them once with
`ExchangeRates.total`.

### The database

[`tables.dart`](lib/core/database/tables.dart) declares six tables. Four
are synced (accounts, categories, transactions, budget limits) and share the
`SyncColumns` mixin: a client-generated `id`, `created_at`, `updated_at`
and a nullable `deleted_at`. Two are local: the exchange rate cache and the
outbox.

`dart run build_runner build` turns the declarations into
`app_database.g.dart`: row classes (`AccountRow`), companions for inserts
and updates, and typed column objects for queries.

Some details worth knowing:

- Enums are stored as text (`textEnum<AccountType>()`), so the database
  stays readable and reordering an enum does not corrupt data.
- Transaction dates are integers like `20261205`. "December" is
  `date BETWEEN 20261201 AND 20261231`, served by an index.
- Sums are done in SQL, grouped by kind and currency, for example in
  `DriftTransactionRepository.watchTotals`. The Dart side only turns rows
  into `MoneyBag`s.
- Search runs in Dart, not with SQL `LIKE`, because SQLite folds only
  ASCII letters and the app is used in German and Turkish.

### Opening the database on each platform

[`connection.dart`](lib/core/database/connection.dart) uses a conditional
export: on mobile `connection_native.dart` opens a file through
drift_flutter; on the web `connection_web.dart` loads SQLite as WebAssembly
(`web/sqlite3.wasm`, with `web/drift_worker.js`). The web version tries
each storage the browser offers, best first, and checks it with a
throwaway database before using it, falling back to memory. This came from
a real failure: an embedded browser reported shared workers but blocked
their network requests, and the demo stayed blank. The two web files are
pinned to the package versions; `tool/check_web_assets.dart` checks them
in CI.

### What happens when a repository saves

Take `DriftTransactionRepository.save`:

1. Checks that need no database: positive amount, not absurdly large, note
   length. Failures return `Err(ValidationFailure(...))` right away.
2. A database transaction starts. Inside it:
   - the account must exist and use the transaction's currency,
   - the category, if given, must exist and have the same kind,
   - the row is inserted or updated (`insertOnConflictUpdate`), keeping
     `created_at` and setting `updated_at` from the clock,
   - `enqueue('transactions', id)` adds the record to the outbox.
3. Any database exception becomes `Err(StorageFailure(...))` through
   `AppDatabase.guard`.

Because step 2 is one transaction, the change and its outbox entry are
saved together or not at all. The outbox keeps one row per record, so a
record edited five times offline is pushed once, in its latest state.

Deleting sets `deleted_at` instead of removing the row. Deleting an account
also marks its transactions deleted; deleting a category leaves its
transactions alone (they show as uncategorized) and removes its budget
limits.

### Exchange rates

[`FrankfurterClient`](lib/features/rates/data/frankfurter_client.dart)
makes one request for all supported currencies against the euro and maps
every error (status code, bad JSON, timeout, no connection) to a
`NetworkFailure`.
[`CachedExchangeRateRepository`](lib/features/rates/data/cached_exchange_rate_repository.dart)
decides when to call it:

| Cache | Network | Result |
| --- | --- | --- |
| younger than 12 h | not asked | cached rates |
| older, or `forceRefresh` | works | new rates, cached |
| older | fails | cached rates, `isStale: true` |
| empty | fails | `Err(NetworkFailure)` |

### Demo data

In demo mode `main` runs [`DemoSeeder`](lib/core/demo/demo_seeder.dart) once,
on an empty database: three accounts (two in euros, one in dollars), ten
categories, six months of transactions including a trip paid in dollars,
and budget limits for this month and the last. It goes through the
repositories, so the sample data passes the same validation as real input,
and a fixed random seed makes it the same on every run.

### Tests

- Domain types: `Money`, `MoneyBag`, conversion and rounding, `LocalDate`
  edge cases (leap years, month ends), `Result`.
- Repositories: a fresh in-memory SQLite database per test
  ([`test/helpers/database.dart`](test/helpers/database.dart)), a
  `FakeClock` and predictable ids. They check validation, created/updated
  timestamps, outbox entries, soft deletes, filters, search, and every
  totals query.
- Rates: a `MockClient` from `package:http/testing.dart` plays the server,
  including a request that never answers (timeout).
- The demo seeder: what it creates, that it runs only once, that no
  account ends below zero.

---

## Stage 3: screens, blocs, widget and golden tests

### How a screen gets its state

Each tab is a page plus one Bloc or Cubit in the feature's `presentation/`
folder. The page creates its bloc through
[`BlocFactory`](lib/core/di/bloc_factory.dart), which holds the
repositories, the id generator and the clock:

```dart
BlocProvider(
  create: (context) =>
      context.read<BlocFactory>().budget(context.mainCurrency)..start(),
  child: Builder(
    builder: (context) => MainCurrencyListener(
      onChanged: context.read<BudgetCubit>().setMainCurrency,
      child: const _BudgetView(),
    ),
  ),
)
```

`BlocFactory` is registered in get_it and handed to `PocketLedgerApp`,
which provides it to the tree. Widgets never read `getIt`; tests build the
same factory around an in-memory database and a fake clock
([`test/helpers/test_app.dart`](test/helpers/test_app.dart)).

Most screens combine several streams: the overview needs this month's
totals, the account balances, the budget and the latest transactions.
[`combineLatest`](lib/core/presentation/combine.dart) waits until every
stream has a value, then emits the list of latest values whenever one of
them changes, and the cubit turns that into one state. A save anywhere
updates every open screen, because every query is a Drift `watch`.

### Bloc or Cubit

- [`TransactionsBloc`](lib/features/transactions/presentation/transactions_bloc.dart):
  the list with month, kind, account and search filters. Search is
  debounced (300 ms) and every filter change restarts the query
  (`restartable()`), so an old query never overwrites a newer one.
- [`TransactionFormBloc`](lib/features/transactions/presentation/transaction_form_bloc.dart):
  the editor. Submit and delete are `droppable()`, so a double tap saves
  once. Errors show only after the first Save (`showErrors`).
- Cubits for the rest: overview, accounts, budget, insights and app
  settings. Their actions are direct calls that return a `Failure?`, which
  the page turns into a snackbar with
  [`failureMessage`](lib/core/presentation/failure_message.dart).

### Money on screen

Amounts are formatted per locale (`€1,000.00`, `1.000,00 €`) with a real
minus sign (U+2212). A total that needed conversion carries a `≈` and is
read by screen readers as "approx.", and a note under it names the date
of the rates ([`RatesNote`](lib/core/presentation/widgets.dart)). The main
currency is an app setting; `MainCurrencyListener` passes a change to the
cubits, which convert again without a new query.

### The screens

- **Overview**: what is left this month, income and spending, total
  balance over all accounts, the budget and the five latest transactions.
- **Transactions**: grouped by day with each day's net, filters as chips,
  search in notes, swipe to delete after a confirmation.
- **Editor**: a full-screen dialog route (`/transactions/new`,
  `/transactions/edit/:id`) for amount, kind, account, category, date and
  note.
- **Budget**: the month's limits with progress, categories without a limit,
  "copy last month", and the categories screen (name, icon, colour).
- **Insights**: spending by category (donut), six months of income and
  spending (bars), and spending per day. Each chart has a text description
  for screen readers, such as "Largest: Food, €80.00, 89 percent".
- **Accounts**: balances in their own currency, add, edit, archive and
  delete. A currency cannot change once the account has transactions.

### Two bugs found on the way

- `watchBalances` listened to the account list with `asyncExpand`, which
  only switches to a new inner stream after the old one ends. A Drift
  stream never ends, so adding or renaming an account did not update the
  balances. It now uses `combineLatest`; a repository test covers it.
- The budget limit dialog disposed its text controller when the dialog's
  future completed, while the closing animation still used it. The dialog
  is now a `StatefulWidget` that owns the controller.

### Widget tests and Drift

Widget tests run in a fake-async zone, and Drift does part of its work
outside it. Three rules keep the tests reliable:

- One-off reads use `get()`, not `watch().first`. A watched query's first
  value may never arrive in the fake zone, which is why the repositories
  gained `getAccounts()` and `getCategories()`.
- The database is closed inside the test while frames are pumped
  (`TestApp.closeIn`), after the app has been unmounted.
- When a filter goes back to an earlier query, Drift may reuse a cached
  stream whose next value comes outside the fake clock. `settleData()`
  gives it one real event-loop turn.

For the same reason the budget and insights cubits no longer wait for the
old subscription to be cancelled before watching a new month.

### Golden tests

[`test/goldens/screens_golden_test.dart`](test/goldens/screens_golden_test.dart)
renders the four tabs on the sample ledger in light and dark, English and
German, and the overview also at 2x: 18 images. They load the real fonts
(Inter and the Material icons) from the font manifest, and accept a
difference of up to 0.5% of the pixels, because anti-aliasing varies
between machines. Fonts render differently on Linux, so they are tagged
`golden` and run in a macOS CI job; the Linux job runs everything else with
coverage. To update them after a deliberate change:

```bash
flutter test --tags golden --update-goldens
```

### Tests

- Blocs and cubits: `bloc_test` against the real repositories on an
  in-memory database, with a fixed clock and fake exchange rates.
- Screens: every tab, the editor, accounts, budget and categories, with
  the actions a user takes (save, validation messages, filters, search,
  swipe to delete, month switching, archive, delete).
- Formatting and failure messages in all three languages.

---

## Stage 4: sync with Supabase

### The server: one migration

[`supabase/migrations/20261206120000_ledger.sql`](supabase/migrations/20261206120000_ledger.sql)
creates the four tables with the same columns as Drift, in snake case,
plus two:

- `user_id uuid default auth.uid()`: the client never sends it; Postgres
  fills it from the signed-in user's token.
- `seq bigint`: set by the trigger from one shared sequence on every write.

The trigger `ledger_before_write` does three things before each insert or
update: refuses a change of `user_id`, skips an update whose `updated_at`
is older than the stored row's (by returning `NULL`, which makes Postgres
write nothing), and assigns the next `seq`. Row-level security allows
`select`, `insert` and `update` where `user_id = (select auth.uid())`; the
`authenticated` role has no `delete` privilege, so deletes can only be
tombstones. `anon` has no privileges at all.

The migration is tested on real Postgres:
[`supabase/tests/rls_test.mjs`](supabase/tests/rls_test.mjs) runs it on
PGlite with a small stand-in for Supabase's `auth` schema and switches
between two users and `anon` (ADR-023).

### The client: interfaces in `domain/`, Supabase in `data/`

```
features/sync/
  domain/   AuthRepository, AuthUser, SyncRemote, SyncException
  data/     SyncEngine, sync_tables.dart,
            SupabaseAuthRepository, SupabaseSyncRemote
  presentation/  SyncBloc, SignInCubit, SignInPage, SyncSection
```

[`SyncRemote`](lib/features/sync/domain/sync_remote.dart) has two
methods, `push(table, records)` and `pull(table, afterSeq:, limit:)`, and
one error type with three kinds: `network`, `unauthorized` and
`rejected`. [`SupabaseSyncRemote`](lib/features/sync/data/supabase_sync_remote.dart)
maps them to PostgREST calls (`upsert` with `onConflict: 'id'`, and
`select().gt('seq', n).order('seq').limit(200)`) and maps Postgres and
HTTP errors to the three kinds. Everything above it works with plain maps,
so the engine tests use [`FakeSyncRemote`](test/helpers/fake_sync_remote.dart),
an in-memory server that follows the same two rules as the trigger.

[`sync_tables.dart`](lib/features/sync/data/sync_tables.dart) describes
each synced Drift table once: how to find rows by id, write them, and turn
a row into server columns and back (camel case to snake case; `user_id` and
`seq` are dropped on the way in). Adding a synced table is one entry in
`syncTables`.

### One run of the engine

[`SyncEngine.sync()`](lib/features/sync/data/sync_engine.dart):

1. **Pull** each table, in the order accounts, categories, transactions,
   budget limits. For each record: if there is no local row, write it; if
   the remote `updated_at` is not newer, skip it (often it is our own push
   coming back); otherwise write it, and if the record also has an outbox
   entry, the local change lost: log both versions in `sync_conflicts` and
   drop the entry. The page and the new cursor are written in one
   transaction, so a crash cannot skip records.
2. **Push** the outbox entries that are due (no `next_attempt_at`, or one
   in the past), per table, 200 at a time. After a successful batch, each
   entry is removed only if the record still has the `updated_at` that was
   sent. On a rejected batch, each entry gets `attempts + 1` and a
   `next_attempt_at` from `backoff()`; on a network or session error the
   run stops.
3. If nothing was rejected, store `last_synced_at`.

Records written by a pull do not go through the repositories, so they do
not enter the outbox and are never sent back.

### When it runs: `SyncBloc`

[`SyncBloc`](lib/features/sync/presentation/sync_bloc.dart) lives as long
as the app (created in `app.dart`, only when sync is configured). It
listens to three streams: the signed-in user, the number of outbox entries
and the number of conflicts. It runs the engine:

- when a user signs in (after `prepareFor`, see ADR-022),
- two seconds after the outbox count goes up (`debounce`, so a burst of
  edits goes out together),
- every five minutes,
- when the app returns to the foreground (`AppLifecycleListener`), and
- on "Sync now".

`SyncRequested` uses `droppable()`: a request while a run is going is
ignored, so runs never overlap. The bloc turns the run's error kind into a
phase for the settings screen: `idle`, `syncing`, `offline`, `rejected` or
`signInAgain`. Sign-out waits for a running sync before removing the local
data, so a run cannot write records back afterwards, and `close()` waits
for it too.

### Sign-in and settings

[`SignInPage`](lib/features/sync/presentation/sign_in_page.dart) is a
full-screen dialog route (`/settings/sign-in`) with one form for signing
in and creating an account. The fields use autofill hints (email, password
or new password), so password managers work. The email and password
length are checked on submit, before anything is sent; server errors come
back as `AuthFailure` with a reason and are shown in the user's language.
On success the page closes; the `SyncBloc` sees the new user through
`watchUser()`.

The settings page shows [`SyncSection`](lib/features/sync/presentation/sync_section.dart):
the account, the status line, the number of changes waiting and of
conflicts, "Sync now" and "Sign out". Sign-out asks first. With unsent
changes the dialog says how many and offers "Sync first" next to "Sign out
anyway": `SignOutRequested(syncFirst: true)` waits for a running sync, runs
one, and signs out only if it succeeded and `SyncEngine.pendingCount()` is
zero (a rejected entry waiting for its backoff counts as unsent). Otherwise
the user stays signed in and a message says the changes could not be sent.
In demo mode the section only explains that sync needs a Supabase project.

### Keeping the demo out of sync

ADR-021 in short: demo mode opens a different database file than sync
mode, the seeder clears the outbox after seeding, and demo mode registers
no auth repository or engine, so `BlocFactory.sync()` returns `null` and no
`SyncBloc` exists. A test checks that the two modes never share a
database, and the seeder test checks that the outbox is empty after
seeding.

### Tests

- Engine: two simulated devices on one fake server, covering offline edits
  on both, conflicts in both directions, tombstones, paging, batching, a
  save during a push, network loss with backoff, a rejected table that
  does not block the others, an expired session, and data ownership.
- Adapters: `SupabaseSyncRemote` and `SupabaseAuthRepository` against a
  mock HTTP client with responses shaped like PostgREST's and GoTrue's.
- `SyncBloc` with a fake auth repository and the real engine; `SignInCubit`
  with `bloc_test`; widget tests for sign-in, sign-up with confirmation,
  offline status, "Sync now" and sign-out.
- SQL: row-level security, the trigger and the constraints on PGlite.
- Drift migration from schema 1 to 2 (the two new sync tables), with data.

## Stage 5: settings, app lock, secure storage, accessibility

### Settings

[`AppSettings`](lib/features/settings/domain/app_settings.dart) holds the
main currency, the language (`system`, `en`, `de`, `tr`), the theme
(`system`, `light`, `dark`) and whether the app lock is on.
[`PrefsSettingsRepository`](lib/features/settings/data/prefs_settings_repository.dart)
stores each one under its own key in shared preferences, as enum names and
the currency code, and falls back to the default for anything it does not
recognise, so a renamed value never crashes the start (ADR-024).

`main.dart` loads the settings before `runApp`, so the first frame has the
chosen theme and language and there is no flash of the wrong one.
[`AppSettingsCubit`](lib/features/settings/presentation/app_settings_cubit.dart)
lives for the app's lifetime in `app.dart`. A `BlocBuilder` around
`MaterialApp.router` sets `themeMode` and `locale` from it, so a change
applies at once to every screen. Each setter emits first and then saves,
and skips a value that did not change.

The [settings page](lib/features/settings/presentation/settings_page.dart)
has three cards: General (currency, language, theme), Security (the app
lock, not on the web) and Sync. Each choice opens a `SimpleDialog` with the
current option checked. Language names are written in their own language
("Deutsch", "Türkçe") and each one carries its own `locale`, so a screen
reader pronounces it correctly.

### The app lock

The rules are in [`AppLockCubit`](lib/features/lock/presentation/app_lock_cubit.dart)
and are plain Dart, tested with a fake clock (ADR-026):

| Event | Effect |
| --- | --- |
| Start with the lock on | locked |
| `inactive` (app switcher, a system sheet) | content covered |
| `hidden` / `paused` | covered, time noted |
| `resumed` after 30 s or more | locked |
| `resumed` sooner | cover removed |
| prompt succeeds | unlocked |
| prompt says `unavailable` (no passcode) | unlocked, lock turned off |
| failed, cancelled, locked out | stays locked, message on the lock screen |

The system prompt makes the app `inactive` for a moment. Without a guard
every prompt would cover and re-lock the app, so lifecycle changes are
ignored while `unlocking` is true.

[`AppLockGate`](lib/features/lock/presentation/app_lock_gate.dart) is
returned by `MaterialApp.builder`, so it sits above the navigator and
covers dialogs too. It listens with an `AppLifecycleListener` and shows the
prompt after the first frame and whenever the app becomes locked. The app
stays built underneath (no state is lost), inside `ExcludeSemantics`,
`ExcludeFocus` and `IgnorePointer` while hidden. The lock screen has a
title, the reason for the last failure in a live region, and an "Unlock"
button. A cancelled prompt does not reopen by itself; the user taps Unlock.

[`LocalAuthDeviceAuth`](lib/features/lock/data/local_auth_device_auth.dart)
is the only class that knows `local_auth`. It maps the plugin's error codes
to five results (`success`, `failed`, `canceled`, `lockedOut`,
`unavailable`) and passes localized titles to the Android and iOS prompts.
Android needs `FlutterFragmentActivity` and an AppCompat theme (ADR-027),
and iOS needs `NSFaceIDUsageDescription`.

Turning the lock on runs the prompt first, from the settings switch. Only a
success saves the setting, so nobody can lock themselves out.

### The session in secure storage

[`SecureSessionStorage`](lib/features/sync/data/secure_session_storage.dart)
replaces `supabase_flutter`'s default session store on iOS and Android with
`flutter_secure_storage` (Keychain, Keystore). The iOS item is readable
after the first unlock and stays on this device (ADR-025). The web keeps
the default. The publishable key is not a secret; it still comes from
`.env` or `--dart-define`, never from git.

### Accessibility audit

[`new_screens_accessibility_test.dart`](test/core/accessibility/new_screens_accessibility_test.dart)
opens Settings in demo mode and signed in with an unsent change, the
sign-out dialog, the currency picker, sign-in (with validation errors
showing) and the lock screen. In both themes it checks tap targets (48 dp
and 44 pt), labels on everything tappable, and text contrast. Each of them
is also laid out at 200% text on a 320 × 640 screen in English, German and
Turkish.

The stage 3 test had covered the tabs at 200%, but with an empty database.
A new test in [`app_shell_test.dart`](test/core/router/app_shell_test.dart)
seeds the sample ledger first. It found overflows in list rows with an
amount beside the title, the budget summary and rows on the Overview and
the Budget tab, the day headers in Transactions, and the card headers with
"See all" in German. They were fixed with two shared widgets
in [`widgets.dart`](lib/core/presentation/widgets.dart) (ADR-028):

- `AmountTile`: a list tile whose amount moves under the subtitle from 150%
  text.
- `SideBySide`: a label and a value in one row, stacked from 150%.

The sign-out dialog, with two paragraphs and three buttons, is now
`scrollable` and fits at 200% in Turkish.

Checklist used for each new screen:

- [x] Every control reachable and named for a screen reader (tooltips on
  icon buttons, labels on fields, headers marked).
- [x] Tap targets at least 48 × 48 dp.
- [x] Contrast AA for text, in light and dark.
- [x] No overflow at 200% text, in every language, on a 320 dp phone.
- [x] Status changes announced (live regions for the sync status, the
  sign-up notice and lock failures).
- [x] Nothing reachable behind a modal layer (lock screen).
- [x] Language names in their own language and locale.

### Tests

- `AppLockCubit`: start, a short trip away and 30 s away, the cover,
  prompt results, lifecycle ignored during the prompt, turning the lock on
  and off.
- `AppLockGate`: prompt at start, failure and retry, waiting for the button
  after a cancel, lock-out message, a removed passcode, cover while
  inactive, re-lock after 30 s, nothing in semantics while locked.
- `LocalAuthDeviceAuth` with a mocked `LocalAuthentication`, including
  every error code.
- Settings: the repository on an in-memory preferences store, the cubit,
  and screen tests for language, theme, currency and the lock switch.
- `SecureSessionStorage` on the plugin's in-memory mock.
- Large-text layout of `AmountTile` and `SideBySide`, and the accessibility
  tests above.

## Stage 6: integration test, releases, web demo

### The integration test

[`integration_test/app_test.dart`](integration_test/app_test.dart) builds the
app the way [`main.dart`](lib/main.dart) does: `configureDependencies` with
the platform's database (`openConnection`), the real
`PrefsSettingsRepository`, demo data, then `PocketLedgerApp`. It uses its own
database name and empties it first, so it never touches the demo's data.
Only the HTTP client for exchange rates is a `MockClient`.

The test adds an expense in the editor, checks it in the list, switches the
language to German in Settings, then "quits": it pumps an empty widget,
calls `resetDependencies()` (which closes the database) and starts again
without clearing anything. The overview must now be in German and the
expense must still be there, read back from storage.

`flutter test integration_test` works on a simulator or device but not on
the web, so CI uses `flutter drive` with
[`test_driver/integration_test.dart`](test_driver/integration_test.dart) and
the runner's chromedriver (ADR-029). Locally it passed on the iOS
simulator.

### Releases

[`fastlane/Fastfile`](fastlane/Fastfile) has `test`, `android build`,
`android internal`, `ios build` and `ios beta` (ADR-030). Each store build:

1. stops if `.env` is missing, so the demo cannot be uploaded;
2. passes `--dart-define-from-file=.env` and a build number (the commit
   count, or `BUILD_NUMBER`);
3. builds with `flutter build appbundle` or `flutter build ipa`;
4. uploads with `upload_to_play_store` (internal track, draft) or
   `upload_to_testflight` with an App Store Connect API key.

Android signing is in [`build.gradle.kts`](android/app/build.gradle.kts):
`android/key.properties` (ignored by git, see the
[example](android/key.properties.example)) gives the upload key; without it
the release build uses the debug key, as before. A bundle built with a
throwaway key was checked to carry that key's certificate. The lanes'
credentials are listed in [`fastlane/README.md`](fastlane/README.md); none
are in the repository.

### The web demo

- **Loading screen.** Loading the app and SQLite's WebAssembly takes a
  moment on a first visit. [`index.html`](web/index.html) shows the icon, a
  "Loading" line in a live region and a progress bar, in light or dark
  following the system, and without animation when reduced motion is on.
  [`flutter_bootstrap.js`](web/flutter_bootstrap.js) starts the engine and
  fades the loading screen out after `runApp`.
- **Page metadata.** `lang`, a description, a theme colour and Open Graph
  tags for link previews.
- **Icon.** A new app icon, drawn in code by
  [`tool/app_icon/app_icon_test.dart`](tool/app_icon/app_icon_test.dart)
  and written in every size for iOS, Android (legacy and adaptive) and the
  web (ADR-031).

The demo still runs without any Supabase values, so the Pages workflow
needs no secrets.

### CI

- The iOS job has `timeout-minutes: 30`. In one run GitHub had no macOS
  runner free and cancelled the job before it started; the timeout does
  not help there (it counts from the start of the job), but it stops a
  stuck build from holding the run open for six hours. No other job waits
  on it.
- A new job runs the integration test in Chrome.
- `dart format` also checks `integration_test/` and `test_driver/`.

---

## What happens when a transaction is added

From the tap on Save to another device, with sync on:

1. **Editor.** `TransactionFormBloc` receives `FormSubmitted`
   (`droppable`, so a double tap saves once), builds a `Transaction` with a
   new UUID, and calls `TransactionRepository.save`.
2. **Repository.** `DriftTransactionRepository.save` validates, then in one
   SQLite transaction checks the account and category, writes the row with
   `updated_at` from the clock, and inserts `('transactions', id)` into the
   outbox.
3. **Screens.** Every open screen watches Drift queries, so the list, the
   overview totals and the budget update at once. The editor closes and
   shows "Transaction saved". Nothing has touched the network.
4. **Sync is scheduled.** The outbox count goes from 0 to 1; `SyncBloc`'s
   debounced listener fires two seconds later and adds `SyncRequested`.
5. **Pull.** The engine asks the server for each table's rows with a
   higher `seq` than it has seen and applies the newer ones.
6. **Push.** The outbox entry is due, so the engine reads the row, converts
   it to server columns and upserts it. In Postgres the trigger checks that
   the stored row is not newer and assigns a new `seq`; row-level security
   checks that `user_id` is the signed-in user.
7. **Done.** The row still has the `updated_at` that was sent, so the
   outbox entry is removed. The settings show "No changes waiting" and the
   new "Last synced" time.
8. **Other device.** On its next run (on resume, after its own changes,
   or within five minutes), its pull sees the new `seq`, finds no local
   row, and writes it. Its screens update through the same Drift streams.

Offline, the run stops at step 5 with a network error, the status says
"Offline", and the entry waits; the next run after the connection is back
sends it.

---

## Interview questions

**Why get_it without injectable?**
Around 25 registrations do not justify a code generation step. One
hand-written function shows the whole object graph, which is easy to read
and to explain. The cost: a missing registration fails at runtime, which
the app-level widget tests catch. See ADR-003.

**Isn't a service locator an anti-pattern?**
Used everywhere, yes: hidden dependencies make code hard to test. Here only
the composition root reads `getIt`. Classes receive what they need through
constructors, and widgets get blocs from `BlocProvider`. So get_it is just
the place where the graph is assembled.

**Why not `ColorScheme.fromSeed`?**
It generates good palettes, but the exact values are not under my control,
so I could not guarantee contrast. With the roles written out, one unit test
checks every pair against WCAG AA, and it already caught two failures.

**How do you handle tablets and the web?**
The shell switches from a bottom bar to a navigation rail at 840 dp, and
`PageBody` caps content width at 720 dp, so lines stay readable.

**How do you test accessibility?**
Contrast in the theme with a unit test; layout at 200% text size, tap
target sizes, labels and rendered text contrast with widget tests, using
Flutter's `meetsGuideline` matchers.

**Why integers for money?**
Floating point cannot represent most decimal fractions, so sums drift by
fractions of a cent. Integers in minor units are exact. Display formatting
and conversion are the only places a decimal value appears.

**How do you handle several currencies?**
Each account has one currency and its transactions use it. Sums stay per
currency in a `MoneyBag` and are converted once with the day's ECB rates.
Rates are cached, so conversion works offline with the last known rates,
and the UI shows their date.

**Why soft deletes?**
A deletion has to reach other devices. A tombstone (`deleted_at`) syncs
like any other change; a removed row would just be missing, and another
device could not tell "deleted" from "not synced yet".

**Why no foreign keys?**
Sync can bring a transaction before its account. Foreign keys would reject
it. The repositories check references when the user saves, which is where
a wrong reference can happen.

**What does `Result` give you over exceptions?**
The type says that a call can fail and how, and `switch` over the sealed
`Failure` is checked for completeness. Exceptions remain for bugs, where
failing loudly is right.

**Why is the budget limit id not random?**
Two offline devices setting the same limit would create two records. With
an id derived from category and month they write the same record, and
last-writer-wins resolves it.

**Why a `BlocFactory` instead of reading get_it in widgets?**
Widgets then depend on one plain object, not on a global. Tests hand the
app a factory built around an in-memory database and a fake clock, and the
same widgets run unchanged.

**Why are the goldens only run on macOS?**
Text rendering differs between platforms, so an image made on a Mac fails
on Linux. Running them on one platform keeps them strict; a small pixel
tolerance absorbs anti-aliasing differences between machines.

**Why is there no `.env` in the repository?**
Secrets never go in git. `.env.example` documents the keys, `.env` is
ignored, and without values the app runs in demo mode, so neither CI nor
the web demo needs secrets.

**How does sync work, in one minute?**
The local database is the truth. Each save writes the record and an
outbox entry in one transaction. A run pulls each table's rows above the
last server `seq` it saw, keeps the newer version by `updated_at`, and
logs a conflict when a pending local change loses. Then it pushes the
outbox in batches; a trigger on the server ignores older writes and gives
each write a new `seq`. See ADR-019.

**Why a server sequence and not timestamps to find changes?**
Device clocks differ and can go backwards. The sequence is assigned by
Postgres on write, so "everything after 1042" is exact, whatever the
clocks say. Timestamps are only used to decide which of two versions is
newer.

**Why pull before push?**
So conflicts are seen. If a local change is older than the server's
version, pushing first would make the server skip it silently. Pulling
first finds the newer version while the local change is still in the
outbox, so both versions can go to the conflict log.

**What if the app is killed during a sync?**
Nothing is lost. Pull pages and their cursor are written in one
transaction. Outbox entries are only removed after the server accepted
them, and pushes are idempotent upserts, so sending one twice is harmless.

**What happens to my data when I sign out?**
It is removed from the device after any running sync finishes; it stays in
the account. The dialog warns about changes that were not sent yet. A
different user signing in on the same device never receives or uploads
the previous user's data (ADR-022).

**How do you test row-level security without a Supabase project?**
The migration runs on PGlite, real Postgres in WebAssembly, with a
stand-in for Supabase's roles and `auth.uid()`. The test switches between
two users and `anon` and checks what each can read and write (ADR-023).

**How does the demo stay out of sync?**
Different database file, an emptied outbox after seeding, and no sync
engine registered in demo mode (ADR-021). Any one of them would be enough.

**How does the app lock work without storing a PIN?**
It asks the operating system to authenticate the user (Face ID, Touch ID,
fingerprint or the device passcode) through `local_auth`. The app only
gets "yes" or a reason for "no", so there is nothing to store or leak. It
locks at start and after 30 seconds in the background (ADR-026).

**Why doesn't the prompt lock the app again right away?**
Showing the system prompt makes the app inactive, which would normally
cover and re-lock it. The cubit ignores lifecycle changes while a prompt
is showing.

**How do you keep amounts out of the app switcher?**
On `inactive` the gate draws a cover over the whole app before the system
takes its snapshot. Checked by hand on the iOS simulator.

**Where is the refresh token kept?**
In the Keychain on iOS and the Keystore on Android, not in shared
preferences. On iOS it is readable after the first unlock, so a background
sync works, and it never moves to another device in a backup (ADR-025).

**Why are settings not in the database?**
The database is per user and is wiped on sign-out; the language and theme
belong to the device. Shared preferences also load in a few milliseconds
before the first frame (ADR-024).

**What did the accessibility audit find?**
Rows that overflowed at 200% text once there was real data (amounts next
to labels, a "See all" button in German), and a dialog that was too tall
in Turkish. Tests with an empty database had
missed them. Rows now reflow above 150% text instead of cutting amounts
(ADR-028).

**What does "Sync first" do when you sign out?**
It runs a sync and signs out only if nothing is left to send. If the
network is down or the server rejected a change, the user stays signed in
and is told why, so nothing is lost without a choice.

**What does the integration test check that widget tests do not?**
That the app works on the platform's own storage: SQLite as WebAssembly in
the browser, a file on a phone, and the real preferences, including a
restart that reads everything back. Widget tests use an in-memory database
in the Dart VM (ADR-029).

**How are store builds signed, and where are the keys?**
Android reads its upload key from `android/key.properties`, which git
ignores; iOS uses Xcode's automatic signing. The upload credentials are
files on the publishing machine, named by environment variables. Nothing
secret is in the repository or in GitHub (ADR-030).

**Why doesn't CI publish to the stores?**
A workflow that publishes needs the store credentials as GitHub secrets,
and anyone who can change a workflow can read them. For a project with one
maintainer, releasing by hand with the same lanes is simpler and safer.
The lanes can move to a protected GitHub environment later.

