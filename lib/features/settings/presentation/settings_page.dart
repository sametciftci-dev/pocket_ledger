import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';

import '../../../l10n/app_localizations.dart';

/// Placeholder until stage 3 builds the screen.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: EmptyState(
        icon: Icons.settings_outlined,
        title: l10n.emptySettingsTitle,
        message: l10n.emptySettingsMessage,
      ),
    );
  }
}
