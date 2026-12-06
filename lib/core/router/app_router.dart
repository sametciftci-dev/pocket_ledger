import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/accounts/presentation/accounts_page.dart';
import '../../features/budget/presentation/budget_page.dart';
import '../../features/insights/presentation/insights_page.dart';
import '../../features/overview/presentation/overview_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/sync/presentation/sign_in_page.dart';
import '../../features/transactions/presentation/transaction_editor_page.dart';
import '../../features/transactions/presentation/transactions_page.dart';
import 'app_shell.dart';
import 'routes.dart';

/// Four tabs keep their own navigation stack and scroll position
/// (`StatefulShellRoute`); Accounts and Settings open above the tabs.
GoRouter createRouter({String initialLocation = Routes.overview}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  StatefulShellBranch tab(String path, Widget page) => StatefulShellBranch(
    routes: [
      GoRoute(
        path: path,
        pageBuilder: (context, state) => NoTransitionPage(child: page),
      ),
    ],
  );

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          tab(Routes.overview, const OverviewPage()),
          tab(Routes.transactions, const TransactionsPage()),
          tab(Routes.budget, const BudgetPage()),
          tab(Routes.insights, const InsightsPage()),
        ],
      ),
      GoRoute(
        path: Routes.accounts,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const AccountsPage(),
      ),
      GoRoute(
        path: Routes.settings,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: Routes.signIn,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) =>
            const MaterialPage(fullscreenDialog: true, child: SignInPage()),
      ),
      GoRoute(
        path: Routes.newTransaction,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) => const MaterialPage(
          fullscreenDialog: true,
          child: TransactionEditorPage(),
        ),
      ),
      GoRoute(
        path: '/transactions/edit/:id',
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) => MaterialPage(
          fullscreenDialog: true,
          child: TransactionEditorPage(id: state.pathParameters['id']),
        ),
      ),
    ],
  );
}
