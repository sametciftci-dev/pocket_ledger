import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/design_system/design_system.dart';
import 'core/router/app_router.dart';
import 'l10n/app_localizations.dart';

/// The root widget. Everything it needs is passed in, so tests can build
/// it with their own config and router.
class PocketLedgerApp extends StatefulWidget {
  const PocketLedgerApp({required this.config, this.router, super.key});

  final AppConfig config;
  final GoRouter? router;

  @override
  State<PocketLedgerApp> createState() => _PocketLedgerAppState();
}

class _PocketLedgerAppState extends State<PocketLedgerApp> {
  late final GoRouter _router = widget.router ?? createRouter();

  @override
  Widget build(BuildContext context) => RepositoryProvider.value(
    value: widget.config,
    child: MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: LedgerTheme.light,
      darkTheme: LedgerTheme.dark,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
    ),
  );
}
