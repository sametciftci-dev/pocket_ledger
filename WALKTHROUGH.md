# Walkthrough

A guided tour of the code, layer by layer, written as each stage is built.
Read it next to the source; file links point to the places described.

Contents:

1. [Stage 1: startup, design system, navigation](#stage-1-startup-design-system-navigation)
2. [Stage 2: domain, Drift, repositories](#stage-2-domain-drift-repositories)
3. [Stage 3: screens, blocs, widget and golden tests](#stage-3-screens-blocs-widget-and-golden-tests)
4. Stage 4: sync with Supabase (coming)
5. Stage 5: app lock, secure storage, localization, accessibility (coming)
6. Stage 6: web demo and release (coming)

At the end: "What happens when a transaction is added" (from stage 4) and
[interview questions](#interview-questions).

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
