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

**Decision.** `AppConfig` reads `SUPABASE_URL` and `SUPABASE_ANON_KEY` from
`--dart-define` (or `--dart-define-from-file=.env`). If either is empty the
app runs in demo mode: local data only, sync off, and a banner saying so.
The repository holds only `.env.example`; `.env` is ignored by git.

**Consequences.** Anyone can clone and run the app, and CI and the web
demo need no secrets. The anon key is a public client key; data is
protected by row-level security (stage 4), and the `service_role` key is
never used in the app.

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
