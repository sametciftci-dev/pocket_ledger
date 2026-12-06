import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/money/currency.dart';

/// App-wide preferences. Stage 5 stores them and adds language, theme and
/// the app lock; for now they live in memory with sensible defaults.
class AppSettings extends Equatable {
  const AppSettings({this.mainCurrency = Currency.eur});

  /// Totals across accounts are shown in this currency.
  final Currency mainCurrency;

  AppSettings copyWith({Currency? mainCurrency}) =>
      AppSettings(mainCurrency: mainCurrency ?? this.mainCurrency);

  @override
  List<Object?> get props => [mainCurrency];
}

class AppSettingsCubit extends Cubit<AppSettings> {
  AppSettingsCubit([super.initial = const AppSettings()]);

  void setMainCurrency(Currency currency) =>
      emit(state.copyWith(mainCurrency: currency));
}
