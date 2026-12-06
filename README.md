# Pocket Ledger

[![CI](https://github.com/sametciftci-dev/pocket_ledger/actions/workflows/ci.yml/badge.svg)](https://github.com/sametciftci-dev/pocket_ledger/actions/workflows/ci.yml)
![coverage](https://raw.githubusercontent.com/sametciftci-dev/pocket_ledger/badges/coverage.svg)
[![Web demo](https://github.com/sametciftci-dev/pocket_ledger/actions/workflows/pages.yml/badge.svg)](https://sametciftci-dev.github.io/pocket_ledger/)

**[Live demo →](https://sametciftci-dev.github.io/pocket_ledger/)** (web build in
demo mode: sample data, stays in your browser)

<p>
  <img src="docs/screenshots/overview.png" width="260" alt="Overview: what is left this month, income, spending, total balance and budget">
  <img src="docs/screenshots/transactions.png" width="260" alt="Transactions grouped by day, with search and filters">
  <img src="docs/screenshots/insights_dark.png" width="260" alt="Insights in dark mode: spending by category and the last six months">
</p>

An offline-first personal finance app for iOS, Android and the web, built
with Flutter: accounts, income and expenses, monthly budgets per category,
charts, several currencies, and sync with Supabase when there is a
connection.

> **Status: Complete.** All six stages are done: architecture and design
> system, the data layer, the screens, sync with Supabase, settings with the
> app lock and the accessibility audit, and release tooling (integration
> test, fastlane lanes, the web demo). What it does not do is listed under
> [Known limitations](#known-limitations).

## What this project demonstrates

| Area | How | Status |
| --- | --- | --- |
| Architecture | Clean Architecture per feature (data / domain / presentation), shared code in `core/` | Done |
| State management | flutter_bloc: Bloc for event-heavy flows (debounced search, restartable queries, droppable submit), Cubit for simple state | Done |
| Dependency injection | get_it, wired by hand in one file ([ADR-003](DECISIONS.md#adr-003-get_it-wired-by-hand-no-injectable)); blocs through a `BlocFactory` | Done |
| Navigation | go_router, `StatefulShellRoute` with four tabs; bottom bar on phones, rail on wide screens | Done |
| Design system | Tokens, explicit light and dark colour roles, type scale, shared components | Done |
| Accessibility | WCAG AA contrast checked by a unit test; every screen and dialog laid out at 200% text with data in all languages; tap target, label and contrast guidelines tested in both themes; charts described to screen readers; rows reflow at large text | Done |
| Localization | English, German, Turkish with gen-l10n; amounts and dates per locale; language picker in Settings, device language by default | Done |
| Local database | Drift (SQLite), WASM on the web; money as integer minor units | Done |
| Offline sync | Outbox, pull then push by a server sequence, last-writer-wins with a conflict log, retry with backoff and jitter | Done |
| Backend | Supabase tables, row-level security, a last-writer-wins trigger, migrations in this repo, tested on Postgres in CI | Done |
| Security | Optional app lock with Face ID, Touch ID, fingerprint or passcode (local_auth), cover in the app switcher; sync session in the Keychain and Keystore (flutter_secure_storage); no secrets in git | Done |
| Error handling | Sealed `Result` and `Failure` types at repository boundaries | Done |
| Multi-currency | ECB rates from Frankfurter, cached offline; sums kept per currency until converted | Done |
| Testing | Unit, bloc, widget, golden, database and integration tests; 85% minimum coverage enforced in CI | Done |
| CI/CD | Format, analyze, test, coverage badge, goldens on macOS, integration test in Chrome, Android APK, iOS build, web demo on GitHub Pages; fastlane lanes for store releases | Done |

## Architecture

For a guided tour of the code, layer by layer, see [CODE_TOUR.md](CODE_TOUR.md).

```mermaid
flowchart TB
  subgraph presentation["presentation (per feature)"]
    W[Widgets] --> B[Blocs / Cubits]
  end
  subgraph domain["domain (per feature)"]
    UC[Entities, repository interfaces]
  end
  subgraph data["data (per feature)"]
    R[Repository implementations]
    L[(Drift / SQLite)]
    RM[Supabase client]
  end
  B --> UC
  R -. implements .-> UC
  R --> L
  R --> RM
  core["core/: design system, router, DI, config, errors"]
```

Dependencies point inwards: presentation and data know the domain, the
domain knows neither. The object graph is built in
[`lib/core/di/injection.dart`](lib/core/di/injection.dart).

### Sync

The local database is the source of truth; the app never waits for the
network. Every save writes the record and an outbox entry in one
transaction. When someone is signed in, `SyncBloc` runs the
[`SyncEngine`](lib/features/sync/data/sync_engine.dart) after sign-in, two
seconds after local changes, every five minutes and when the app returns
to the foreground.

```mermaid
sequenceDiagram
  participant UI as Screen
  participant DB as Drift (SQLite)
  participant E as SyncEngine
  participant S as Supabase (Postgres + RLS)
  UI->>DB: save record + outbox entry (one transaction)
  Note over E: after sign-in, 2 s after changes,<br/>every 5 min, on resume
  E->>S: pull rows with seq > last seen, per table
  S-->>E: newer rows
  E->>DB: write if newer (updated_at); log a conflict if a<br/>pending local change lost
  E->>DB: read due outbox entries
  E->>S: upsert in batches of 200
  S->>S: trigger: ignore older updated_at, assign new seq
  E->>DB: remove entries whose record did not change meanwhile
  Note over E,S: network error: stop, keep the outbox;<br/>rejected batch: retry after 5 s × 2ⁿ (max 1 h, ±20%)
```

The rules, and the races they leave, are in
[ADR-019](DECISIONS.md#adr-019-sync-protocol-server-sequence-last-writer-wins-pull-before-push).

## Project structure

```
lib/
  main.dart               reads config, starts Supabase (or seeds demo data), runs the app
  app.dart                MaterialApp.router: themes, locales, router; sync for the app's lifetime
  core/
    config/               AppConfig from --dart-define, demo mode
    database/             Drift tables, AppDatabase, outbox, platform connection
    demo/                 sample data for demo mode
    design_system/        tokens, palette, colour roles, theme, components
    di/                   get_it registrations (the whole object graph)
    error/                Result, Failure
    ids/                  UUID v4 and v5 ids
    money/                Currency, Money, MoneyBag, ExchangeRates
    router/               routes, go_router setup, shell with tabs
    time/                 Clock, LocalDate, YearMonth
  features/
    accounts/ categories/ transactions/ budget/ rates/
      domain/             entities and repository interfaces
      data/               Drift (and HTTP) implementations
    sync/
      domain/             AuthRepository, SyncRemote
      data/               SyncEngine, Supabase auth and remote, secure session storage
      presentation/       SyncBloc, sign-in page, settings section
    settings/             AppSettings, stored in shared preferences; settings page
    lock/                 DeviceAuth (local_auth), AppLockCubit, AppLockGate
    overview/ insights/
    */presentation/       pages, blocs and cubits
  core/presentation/      formatting, shared widgets, failure messages
  l10n/                   app_en.arb, app_de.arb, app_tr.arb (+ generated)
drift_schemas/            schema snapshots for migration tests
supabase/migrations/      server tables, trigger, row-level security
supabase/tests/           database tests on Postgres (PGlite, run with Node)
test/                     mirrors lib/
test/goldens/             golden images (run on macOS, tag `golden`)
integration_test/         the whole app on real platform storage
test_driver/              runs integration_test/ in a browser (flutter drive)
fastlane/                 release lanes for the Play Store and TestFlight
docs/screenshots/         README screenshots
tool/coverage.dart        coverage check and badge, skips generated code
tool/app_icon/            draws the app icon in every size
```

## Getting started

Requires Flutter 3.50 or newer.

```bash
flutter pub get
```

Run in demo mode (no backend, sample data):

```bash
flutter run
```

### Sync with your own Supabase project

1. Create a project at [supabase.com](https://supabase.com) (the free plan
   is enough).
2. Create the tables: paste
   [`supabase/migrations/20261206120000_ledger.sql`](supabase/migrations/20261206120000_ledger.sql)
   into the SQL editor and run it, or with the Supabase CLI:

   ```bash
   supabase link --project-ref <your-project-ref>
   ```

   ```bash
   supabase db push
   ```

3. Authentication: the email provider is on by default. With "Confirm
   email" on, a new account signs in after following the link in the
   email; turn it off for quick local testing.
4. Copy `.env.example` to `.env` and fill in the project URL and the
   publishable key (Project Settings → API Keys). Then:

   ```bash
   flutter run --dart-define-from-file=.env
   ```

`.env` is ignored by git. Only the publishable key goes into the app; it is
public by design, and row-level security limits every user to their own
rows. Never put a secret or `service_role` key in the app.

With sync on, the app uses its own local database (`pocket_ledger_sync`),
separate from the demo's, so sample data can never reach an account
([ADR-021](DECISIONS.md#adr-021-demo-data-never-syncs)). Data entered
before signing in is added to the first account that signs in; signing out
removes the data from the device
([ADR-022](DECISIONS.md#adr-022-local-data-belongs-to-one-user-sign-out-removes-it)).

The web build runs SQLite as WebAssembly. `web/sqlite3.wasm` and
`web/drift_worker.js` are pinned to the `sqlite3` and `drift` package
versions in `pubspec.lock`; after upgrading either package, replace the
files and update `web/web_assets.json` (see
[ADR-009](DECISIONS.md#adr-009-drift-sqlite-as-the-source-of-truth)). CI
checks this with `dart run tool/check_web_assets.dart`.

After changing a table, regenerate the database code:

```bash
dart run build_runner build
```

## Tests

```bash
flutter test --coverage --exclude-tags golden
dart run tool/coverage.dart --min=85
flutter test --tags golden    # on macOS; add --update-goldens after a deliberate UI change
```

Repository tests run against an in-memory SQLite database with a fake
clock; the exchange rate client is tested with a mock HTTP client. The
contrast test checks every text and background pair of both themes
against WCAG AA. The shell tests switch tabs, open pushed screens, check the
navigation rail on wide screens, all three languages, and lay the app out at
200% text size on a small phone.

Bloc and widget tests run the real repositories on an in-memory database
with a fixed clock. The screen tests add, edit and delete transactions,
use the filters and search, set budget limits and manage accounts and
categories. Golden tests render the four tabs in light and dark, English
and German ([ADR-017](DECISIONS.md#adr-017-golden-tests-on-macos-only-with-real-fonts-and-a-tolerance)).

Settings and the app lock are tested with a fake device authenticator: the
lock at start, a failed and a cancelled attempt, lock-out, the 30-second
grace period, the cover while inactive, and turning the lock on only after
a successful prompt. The accessibility tests open Settings (demo and signed
in), the sign-out and picker dialogs, sign-in and the lock screen, and
check them in both themes and at 200% text in every language.

Sync is tested at three levels. The engine runs two simulated devices
against an in-memory server with the same rules as the real one (sequence,
last-writer-wins): offline edits, conflicts both ways, paging, batches,
backoff, rejected tables, an expired session. The Supabase adapters are
tested against recorded HTTP responses. The SQL migration runs on real
Postgres (PGlite, Postgres compiled to WebAssembly) with a stand-in `auth`
schema, which checks row-level security, the trigger and the constraints
([ADR-023](DECISIONS.md#adr-023-the-migration-is-tested-on-postgres-with-pglite)):

```bash
cd supabase/tests && npm ci && npm test
```

The integration test runs the whole app on the platform's own storage
(SQLite as WebAssembly in the browser, a file on iOS and Android, the real
preferences): it adds an expense, switches the language, quits and starts
again ([ADR-029](DECISIONS.md#adr-029-one-integration-test-on-real-platform-storage-run-on-the-web-in-ci)):

```bash
flutter test integration_test -d <simulator or device>
```

In a browser it needs chromedriver on port 4444, as in CI:

```bash
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart -d web-server --browser-name=chrome
```

## CI/CD

- **[CI](.github/workflows/ci.yml)**: format, `flutter analyze --fatal-infos`,
  tests with an 85% coverage minimum, coverage badge; a release APK (signed
  with the debug key, for testing only) as a build artifact; an iOS release
  build without code signing; golden tests in a macOS job; the
  integration test in headless Chrome; the SQL migration and its
  row-level security on Postgres.
- **[Web demo](.github/workflows/pages.yml)**: every push to `main` builds
  the web app in demo mode and publishes it to GitHub Pages.
- **[Releases](fastlane/README.md)**: fastlane lanes build signed store
  builds and upload them to the Play internal track and to TestFlight. They
  run by hand on the publishing machine; no store credentials are in the
  repository or in GitHub
  ([ADR-030](DECISIONS.md#adr-030-store-releases-are-made-by-hand-with-fastlane-ci-never-holds-store-credentials)).

## Known limitations

- **Budget limits in another currency.** A limit keeps the currency it was
  set in, which is the main currency at that time. After the main currency
  changes, older limits stay in the old currency: the limit dialog edits
  them in that currency, and the total budget converts them with the day's
  rates, so it moves with exchange rates. Changing a limit's currency means
  removing it and setting it again. Converting spending into a limit's
  currency has unit tests, but this case has no screen tests.
- **No transfers between accounts**, and a transaction always uses its
  account's currency
  ([ADR-010](DECISIONS.md#adr-010-money-as-integer-minor-units-one-currency-per-account)).
- **Daily ECB reference rates**, not the rate a bank charged
  ([ADR-015](DECISIONS.md#adr-015-exchange-rates-from-frankfurter-cached-for-12-hours)).
- **Sync is last-writer-wins per record**, by the device's clock. A device
  with a wrong clock can win or lose against the true order. Losing local
  changes are kept in a conflict log on the device, which the settings
  only count; there is no screen to view or restore them yet.
- **Sync is not live.** Other devices' changes arrive on the next run (on
  resume, after local changes, or every five minutes), not through
  Supabase Realtime.
- **Not yet run against a live Supabase project.** Sync is tested with a
  simulated server, recorded HTTP responses and the migration on real
  Postgres (PGlite), but not end to end against a hosted project.
- **Two rare races** in the sync protocol are accepted and documented in
  [ADR-019](DECISIONS.md#adr-019-sync-protocol-server-sequence-last-writer-wins-pull-before-push).
- **"Sign out anyway" loses unsent changes.** The confirmation says how
  many and offers to sync first.
- **The local database is not encrypted**
  ([ADR-008](DECISIONS.md#adr-008-database-encryption-is-optional-not-in-the-first-version)).
  The device passcode and the optional app lock protect it; the lock is a
  privacy screen, not encryption.
- **No app lock on the web**, and the web keeps the sync session in the
  browser's `localStorage`
  ([ADR-025](DECISIONS.md#adr-025-the-sync-session-is-kept-in-the-keychain-and-keystore)).
- **Settings stay on the device.** The main currency, language and theme
  do not sync ([ADR-024](DECISIONS.md#adr-024-settings-live-in-shared-preferences-not-the-database)).
- **No password reset or sign-in with Apple or Google.** Sync accounts use
  email and password only
  ([ADR-020](DECISIONS.md#adr-020-email-and-password-sign-in-with-supabase-auth)).
- **Three languages**: English, German and Turkish. Other device
  languages fall back to English.
- **Integration test in CI runs on the web only.** On iOS and Android it is
  run by hand on a simulator or device
  ([ADR-029](DECISIONS.md#adr-029-one-integration-test-on-real-platform-storage-run-on-the-web-in-ci)).
- **Not published to the app stores.** The release lanes are ready; the
  web demo is the public build.

## Development process

I defined the product scope, the architecture and the key technical
decisions: Bloc with the repository pattern, an offline-first Drift store
with an outbox, last-writer-wins sync with a conflict log, and integer
money. These are recorded in [DECISIONS.md](DECISIONS.md).

Implementation and tests were written with Claude Code as an agentic coding
tool, in six staged milestones. Each stage ended with a checkpoint: I
reviewed the summary, the design decisions and the test results before
approving the push, and redirected the work where needed (for example,
keeping demo data out of sync, adding a "sync first" option on sign-out,
and narrowing the scope).

Quality gates were automated rather than trusted: strict analysis, 375
tests at 92.5% coverage, golden tests, Postgres/RLS checks in CI, and
accessibility audits.

## License

MIT. See [LICENSE](LICENSE).
