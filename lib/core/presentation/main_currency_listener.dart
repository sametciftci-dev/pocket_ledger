import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/settings/presentation/app_settings_cubit.dart';
import '../money/currency.dart';

/// Calls [onChanged] when the user picks another main currency.
class MainCurrencyListener extends StatelessWidget {
  const MainCurrencyListener({
    required this.onChanged,
    required this.child,
    super.key,
  });

  final ValueChanged<Currency> onChanged;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      BlocListener<AppSettingsCubit, AppSettings>(
        listenWhen: (a, b) => a.mainCurrency != b.mainCurrency,
        listener: (context, s) => onChanged(s.mainCurrency),
        child: child,
      );
}

extension MainCurrencyContext on BuildContext {
  Currency get mainCurrency => read<AppSettingsCubit>().state.mainCurrency;
}
