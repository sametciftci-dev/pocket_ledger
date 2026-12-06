# Pocket Ledger

[![CI](https://github.com/sametciftci-dev/pocket_ledger/actions/workflows/ci.yml/badge.svg)](https://github.com/sametciftci-dev/pocket_ledger/actions/workflows/ci.yml)
![coverage](https://raw.githubusercontent.com/sametciftci-dev/pocket_ledger/badges/coverage.svg)
[![Web demo](https://github.com/sametciftci-dev/pocket_ledger/actions/workflows/pages.yml/badge.svg)](https://sametciftci-dev.github.io/pocket_ledger/)

**[Live demo →](https://sametciftci-dev.github.io/pocket_ledger/)** (web build in
demo mode: sample data, stays in your browser)

An offline-first personal finance app for iOS, Android and the web, built
with Flutter: accounts, income and expenses, monthly budgets per category,
charts, several currencies, and sync with Supabase when there is a
connection.

> **Work in progress: stage 2/6.** Done so far: project structure, design
> system, navigation shell, CI, the web demo pipeline, and the data layer
> (domain, Drift database, repositories, exchange rates, demo data). The
> screens below the tabs are placeholders until stage 3; screenshots follow
> then.

## What this project demonstrates

| Area | How | Status |
| --- | --- | --- |
| Architecture | Clean Architecture per feature (data / domain / presentation), shared code in `core/` | Domain and data done |
| State management | flutter_bloc: Bloc for event-heavy flows, Cubit for simple state | Stage 3 |
| Dependency injection | get_it, wired by hand in one file ([ADR-003](DECISIONS.md#adr-003-get_it-wired-by-hand-no-injectable)) | In place |
| Navigation | go_router, `StatefulShellRoute` with four tabs; bottom bar on phones, rail on wide screens | Done |
| Design system | Tokens, explicit light and dark colour roles, type scale, shared components | Done |
| Accessibility | WCAG AA contrast checked by a unit test, 200% text scale tested, tap target and label guidelines tested | Done for the shell |
| Localization | English, German, Turkish with gen-l10n | Done for the shell |
| Local database | Drift (SQLite), WASM on the web; money as integer minor units | Done |
| Offline sync | Outbox, last-writer-wins with a conflict log, retry with backoff | Outbox in place; engine in stage 4 |
| Backend | Supabase tables, row-level security, migrations in this repo | Stage 4 |
| Security | Biometric lock (local_auth), flutter_secure_storage | Stage 5 |
| Error handling | Sealed `Result` and `Failure` types at repository boundaries | Done |
| Multi-currency | ECB rates from Frankfurter, cached offline; sums kept per currency until converted | Done |
| Testing | Unit, bloc, widget, golden, integration; 85% minimum coverage enforced in CI | Unit tests for domain, repositories (in-memory SQLite) and rates |
| CI/CD | Format, analyze, test, coverage badge, Android APK, iOS build, web demo on GitHub Pages, fastlane lanes | CI and Pages in place; fastlane in stage 6 |

## Architecture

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

The sync flow diagram is added with stage 4.

## Project structure

```
lib/
  main.dart               reads config, registers dependencies, seeds demo data, runs the app
  app.dart                MaterialApp.router: themes, locales, router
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
    */presentation/       screens (stage 3)
  l10n/                   app_en.arb, app_de.arb, app_tr.arb (+ generated)
drift_schemas/            schema snapshots for migration tests
test/                     mirrors lib/
tool/coverage.dart        coverage check and badge, skips generated code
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

To sync with your own Supabase project, copy `.env.example` to `.env`, fill
in the project URL and anon key, then:

```bash
flutter run --dart-define-from-file=.env
```

`.env` is ignored by git. Only the public anon key goes into the app; row
level security protects the data. Setup of the Supabase project is
documented with stage 4.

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
flutter test --coverage
dart run tool/coverage.dart --min=85
```

Repository tests run against an in-memory SQLite database with a fake
clock; the exchange rate client is tested with a mock HTTP client. The
contrast test checks every text and background pair of both themes
against WCAG AA. The shell tests switch tabs, open pushed screens, check the
navigation rail on wide screens, all three languages, and lay the app out at
200% text size on a small phone.

## CI/CD

- **[CI](.github/workflows/ci.yml)**: format, `flutter analyze --fatal-infos`,
  tests with an 85% coverage minimum, coverage badge; a release APK (signed
  with the debug key, for testing only) as a build artifact; an iOS release
  build without code signing.
- **[Web demo](.github/workflows/pages.yml)**: every push to `main` builds
  the web app in demo mode and publishes it to GitHub Pages.

## Development process

> _Draft, to be finalized by the author._

I set the architecture, the technical decisions (recorded in
[DECISIONS.md](DECISIONS.md)) and the scope of each stage. Claude Code was
used agentically for the implementation and the tests, stage by stage. I
reviewed every change before it was committed, and each stage ended with a
review before it was pushed.

[WALKTHROUGH.md](WALKTHROUGH.md) explains the code layer by layer.

## License

MIT. See [LICENSE](LICENSE).
