import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/bloc_factory.dart';
import '../../../core/money/currency.dart';
import '../../../core/presentation/currency_names.dart';
import '../../../core/presentation/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../lock/domain/device_auth.dart';
import '../../lock/presentation/app_lock_cubit.dart';
import '../../sync/presentation/sync_section.dart';
import 'app_settings_cubit.dart';

/// Language names in their own language, as language pickers show them.
const _languageNames = {
  AppLanguage.en: 'English',
  AppLanguage.de: 'Deutsch',
  AppLanguage.tr: 'Türkçe',
};

/// General preferences, the app lock and sync.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, this.showAppLock = !kIsWeb});

  /// The app lock needs the device's authentication, which the web lacks.
  final bool showAppLock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasSync = context.read<BlocFactory>().hasSync;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        children: [
          PageBody(
            child: Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionCard(
                    title: l10n.settingsGeneral,
                    padding: const EdgeInsets.symmetric(vertical: Space.lg),
                    child: const _GeneralSection(),
                  ),
                  if (showAppLock) ...[
                    const SizedBox(height: Space.lg),
                    SectionCard(
                      title: l10n.settingsSecurity,
                      padding: const EdgeInsets.symmetric(vertical: Space.lg),
                      child: const _AppLockTile(),
                    ),
                  ],
                  const SizedBox(height: Space.lg),
                  SectionCard(
                    title: l10n.settingsSync,
                    child: hasSync
                        ? const SyncSection()
                        : Text(l10n.syncDemoMode),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GeneralSection extends StatelessWidget {
  const _GeneralSection();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.watch<AppSettingsCubit>().state;
    final cubit = context.read<AppSettingsCubit>();
    String languageName(AppLanguage l) =>
        _languageNames[l] ?? l10n.languageSystem;
    String themeName(ThemePreference t) => switch (t) {
      ThemePreference.system => l10n.themeSystem,
      ThemePreference.light => l10n.themeLight,
      ThemePreference.dark => l10n.themeDark,
    };

    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.payments_outlined),
          title: Text(l10n.settingsMainCurrency),
          subtitle: Text(
            '${settings.mainCurrency.code} · '
            '${currencyName(l10n, settings.mainCurrency)}',
          ),
          onTap: () async {
            final picked = await _choose<Currency>(
              context,
              title: l10n.settingsMainCurrency,
              hint: l10n.settingsMainCurrencyHint,
              options: Currency.values,
              selected: settings.mainCurrency,
              label: (c) => '${c.code} · ${currencyName(l10n, c)}',
            );
            if (picked != null) await cubit.setMainCurrency(picked);
          },
        ),
        ListTile(
          leading: const Icon(Icons.language),
          title: Text(l10n.settingsLanguage),
          subtitle: Text(languageName(settings.language)),
          onTap: () async {
            final picked = await _choose<AppLanguage>(
              context,
              title: l10n.settingsLanguage,
              options: AppLanguage.values,
              selected: settings.language,
              label: languageName,
              // Each name in its own language, read in that language.
              locale: (l) => switch (l.code) {
                final code? => Locale(code),
                null => null,
              },
            );
            if (picked != null) await cubit.setLanguage(picked);
          },
        ),
        ListTile(
          leading: const Icon(Icons.contrast),
          title: Text(l10n.settingsTheme),
          subtitle: Text(themeName(settings.theme)),
          onTap: () async {
            final picked = await _choose<ThemePreference>(
              context,
              title: l10n.settingsTheme,
              options: ThemePreference.values,
              selected: settings.theme,
              label: themeName,
            );
            if (picked != null) await cubit.setTheme(picked);
          },
        ),
      ],
    );
  }
}

/// A list of options with the current one checked. Returns the pick, or
/// null if the dialog was dismissed.
Future<T?> _choose<T>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required T selected,
  required String Function(T) label,
  String? hint,
  Locale? Function(T)? locale,
}) => showDialog<T>(
  context: context,
  builder: (context) => SimpleDialog(
    title: Text(title),
    children: [
      if (hint != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.sm),
          child: Text(hint, style: Theme.of(context).textTheme.bodySmall),
        ),
      for (final option in options)
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: Space.xl),
          selected: option == selected,
          title: Text(label(option), locale: locale?.call(option)),
          trailing: option == selected ? const Icon(Icons.check) : null,
          onTap: () => Navigator.pop(context, option),
        ),
    ],
  ),
);

class _AppLockTile extends StatefulWidget {
  const _AppLockTile();

  @override
  State<_AppLockTile> createState() => _AppLockTileState();
}

class _AppLockTileState extends State<_AppLockTile> {
  late final Future<bool> _available = context
      .read<BlocFactory>()
      .deviceAuth
      .isAvailable();

  Future<void> _turnOn() async {
    final l10n = AppLocalizations.of(context);
    final settings = context.read<AppSettingsCubit>();
    // The user proves they can unlock before the lock can keep them out.
    final result = await context.read<AppLockCubit>().unlock(
      reason: l10n.settingsAppLockReason,
      title: l10n.settingsAppLock,
      cancelLabel: l10n.cancel,
    );
    if (!mounted) return;
    switch (result) {
      case UnlockResult.success:
        await settings.setAppLock(enabled: true);
      case UnlockResult.unavailable:
        showMessage(context, l10n.settingsAppLockUnavailable);
      case UnlockResult.lockedOut:
        showMessage(context, l10n.lockLockedOut);
      case UnlockResult.failed || UnlockResult.canceled:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final enabled = context.watch<AppSettingsCubit>().state.appLock;
    final unlocking = context.select((AppLockCubit c) => c.state.unlocking);
    return FutureBuilder<bool>(
      future: _available,
      builder: (context, snapshot) {
        final available = snapshot.data ?? false;
        return SwitchListTile(
          secondary: const Icon(Icons.lock_outline),
          title: Text(l10n.settingsAppLock),
          subtitle: Text(
            available || enabled
                ? l10n.settingsAppLockHint
                : l10n.settingsAppLockUnavailable,
          ),
          value: enabled,
          // Turning it off is always possible.
          onChanged: unlocking || (!available && !enabled)
              ? null
              : (on) => on
                    ? _turnOn()
                    : context.read<AppSettingsCubit>().setAppLock(
                        enabled: false,
                      ),
        );
      },
    );
  }
}
