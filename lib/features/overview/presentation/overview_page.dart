import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/router/top_bar_actions.dart';
import '../../../l10n/app_localizations.dart';

/// Placeholder until stage 3 builds the screen.
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final demo = context.read<AppConfig>().isDemoMode;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navOverview),
        actions: const [TopBarActions()],
      ),
      body: Column(
        children: [
          if (demo) const DemoModeBanner(),
          Expanded(
            child: EmptyState(
              icon: Icons.space_dashboard_outlined,
              title: l10n.emptyOverviewTitle,
              message: l10n.emptyOverviewMessage,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tells the user that nothing is synced in demo mode.
class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PageBody(
      child: Container(
        margin: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.md,
        ),
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.cloud_off_outlined,
                size: Sizes.iconSm,
                color: scheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Text(
                AppLocalizations.of(context).demoModeBanner,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
