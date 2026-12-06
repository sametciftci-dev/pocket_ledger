import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/bloc_factory.dart';
import '../../../core/presentation/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../sync/presentation/sync_section.dart';

/// Settings. Stage 4 adds sync; stage 5 adds currency, language, theme and
/// the app lock.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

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
                    title: l10n.settingsSync,
                    child: hasSync
                        ? const SyncSection()
                        : Text(l10n.syncDemoMode),
                  ),
                  const SizedBox(height: Space.lg),
                  Text(
                    l10n.emptySettingsMessage,
                    style: Theme.of(context).textTheme.bodySmall,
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
