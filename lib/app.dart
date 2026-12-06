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
import 'features/lock/domain/device_auth.dart';
import 'features/lock/presentation/app_lock_cubit.dart';
import 'features/lock/presentation/app_lock_gate.dart';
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
    this.settings = const AppSettings(),
    this.router,
    super.key,
  });

  final AppConfig config;

  /// Creates each screen's bloc.
  final BlocFactory blocs;

  /// The settings saved on this device, loaded before the first frame so
  /// the app opens in the right language and theme.
  final AppSettings settings;
  final GoRouter? router;

  @override
  State<PocketLedgerApp> createState() => _PocketLedgerAppState();
}

class _PocketLedgerAppState extends State<PocketLedgerApp> {
  late final GoRouter _router = widget.router ?? createRouter();

  /// Lives as long as the app, so sync runs on every screen. Null in demo
  /// mode.
  late final SyncBloc? _sync = widget.blocs.sync();
  late final AppSettingsCubit _settings = widget.blocs.appSettings(
    widget.settings,
  );
  late final AppLockCubit _lock = widget.blocs.appLock(
    enabled: widget.settings.appLock,
  );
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
    _settings.close();
    _lock.close();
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
        BlocProvider.value(value: _settings),
        BlocProvider.value(value: _lock),
        if (_sync case final sync?) BlocProvider.value(value: sync),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<AppSettingsCubit, AppSettings>(
            listenWhen: (a, b) => a.appLock != b.appLock,
            listener: (_, s) => _lock.setEnabled(enabled: s.appLock),
          ),
          // The device no longer has a passcode: the lock cannot work.
          BlocListener<AppLockCubit, AppLockState>(
            listenWhen: (a, b) =>
                b.lastResult == UnlockResult.unavailable &&
                a.lastResult != b.lastResult,
            listener: (_, _) => _settings.setAppLock(enabled: false),
          ),
        ],
        child: BlocBuilder<AppSettingsCubit, AppSettings>(
          buildWhen: (a, b) => a.language != b.language || a.theme != b.theme,
          builder: (context, settings) => _app(settings),
        ),
      ),
    ),
  );

  Widget _app(AppSettings settings) => MaterialApp.router(
    onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
    debugShowCheckedModeBanner: false,
    theme: LedgerTheme.light,
    darkTheme: LedgerTheme.dark,
    themeMode: switch (settings.theme) {
      ThemePreference.system => ThemeMode.system,
      ThemePreference.light => ThemeMode.light,
      ThemePreference.dark => ThemeMode.dark,
    },
    locale: switch (settings.language.code) {
      final code? => Locale(code),
      null => null,
    },
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      // Cupertino widgets appear on iOS (text selection, date pickers).
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: supportedLocales,
    routerConfig: _router,
    builder: (context, child) => AppLockGate(child: child!),
  );
}
