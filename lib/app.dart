import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/design_system/design_system.dart';
import 'core/di/bloc_factory.dart';
import 'core/router/app_router.dart';
import 'features/settings/presentation/app_settings_cubit.dart';
import 'features/sync/presentation/sync_bloc.dart';
import 'l10n/app_localizations.dart';

/// The app's languages. English comes first because Flutter falls back to
/// the first entry for a language it does not support.
const supportedLocales = [Locale('en'), Locale('de'), Locale('tr')];

/// The root widget. Everything it needs is passed in, so tests can build
/// it with their own config and router.
class PocketLedgerApp extends StatefulWidget {
  const PocketLedgerApp({
    required this.config,
    required this.blocs,
    this.router,
    super.key,
  });

  final AppConfig config;

  /// Creates each screen's bloc.
  final BlocFactory blocs;
  final GoRouter? router;

  @override
  State<PocketLedgerApp> createState() => _PocketLedgerAppState();
}

class _PocketLedgerAppState extends State<PocketLedgerApp> {
  late final GoRouter _router = widget.router ?? createRouter();

  /// Lives as long as the app, so sync runs on every screen. Null in demo
  /// mode.
  late final SyncBloc? _sync = widget.blocs.sync();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      // Back in the foreground: fetch what other devices changed.
      onResume: () => _sync?.add(const SyncRequested()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _sync?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider.value(value: widget.config),
      RepositoryProvider.value(value: widget.blocs),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AppSettingsCubit()),
        if (_sync case final sync?) BlocProvider.value(value: sync),
      ],
      child: MaterialApp.router(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        debugShowCheckedModeBanner: false,
        theme: LedgerTheme.light,
        darkTheme: LedgerTheme.dark,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          // Cupertino widgets appear on iOS (text selection, date pickers).
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: supportedLocales,
        routerConfig: _router,
      ),
    ),
  );
}
