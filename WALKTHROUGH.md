# Walkthrough

A guided tour of the code, layer by layer, written as each stage is built.
Read it next to the source; file links point to the places described.

Contents:

1. [Stage 1: startup, design system, navigation](#stage-1-startup-design-system-navigation)
2. Stage 2: domain, Drift, repositories (coming)
3. Stage 3: screens and blocs (coming)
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
   in get_it. Right now that is only the config; later stages add the
   database, repositories and the sync engine here, in order.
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

**Why is there no `.env` in the repository?**
Secrets never go in git. `.env.example` documents the keys, `.env` is
ignored, and without values the app runs in demo mode, so neither CI nor
the web demo needs secrets.
