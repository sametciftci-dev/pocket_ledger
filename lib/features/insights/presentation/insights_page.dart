import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/bloc_factory.dart';
import '../../../core/money/money.dart';
import '../../../core/presentation/formatting.dart';
import '../../../core/presentation/main_currency_listener.dart';
import '../../../core/presentation/widgets.dart';
import '../../../core/router/top_bar_actions.dart';
import '../../../core/time/local_date.dart';
import '../../../l10n/app_localizations.dart';
import 'insights_cubit.dart';

/// Charts of spending by category, over six months, and per day.
///
/// Each chart is one image to screen readers, with a sentence that says
/// what it shows; the legend and lists below carry the details.
class InsightsPage extends StatelessWidget {
  const InsightsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        context.read<BlocFactory>().insights(context.mainCurrency)..start(),
    child: Builder(
      builder: (context) => MainCurrencyListener(
        onChanged: context.read<InsightsCubit>().setMainCurrency,
        child: const _InsightsView(),
      ),
    ),
  );
}

class _InsightsView extends StatelessWidget {
  const _InsightsView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<InsightsCubit>();
    final state = context.watch<InsightsCubit>().state;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navInsights),
        actions: const [TopBarActions()],
      ),
      body: PageBody(
        child: Column(
          children: [
            MonthSwitcher(
              month: state.month,
              latest: context.today.yearMonth,
              onChanged: cubit.showMonth,
            ),
            Expanded(
              child: state.loading
                  ? const Center(child: CircularProgressIndicator())
                  : state.isEmpty
                  ? EmptyState(
                      icon: Icons.insights_outlined,
                      title: l10n.emptyInsightsTitle,
                      message: l10n.emptyInsightsMessage,
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        Space.lg,
                        0,
                        Space.lg,
                        Space.xxl,
                      ),
                      children: [
                        if (state.slices.isNotEmpty) ...[
                          _CategoryCard(state),
                          const SizedBox(height: Space.md),
                        ],
                        _MonthsCard(state),
                        const SizedBox(height: Space.md),
                        _DailyCard(state),
                        if (state.missingRates) ...[
                          const SizedBox(height: Space.md),
                          const RatesNote(rates: null, missing: true),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard(this.state);

  final InsightsState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final money = context.money;
    final palette = context.ledgerColors.categorical;
    final outline = Theme.of(context).colorScheme.outline;
    final surface = Theme.of(context).colorScheme.surfaceContainerLow;
    final total = state.slices.fold(0, (s, x) => s + x.amount.minor);
    int percent(Money m) => total == 0 ? 0 : (m.minor * 100 / total).round();
    Color colorOf(CategorySlice s) => s.category == null
        ? outline
        : palette[s.category!.colorIndex % palette.length];
    final largest = state.slices.first;
    final largestName = largest.category?.name ?? l10n.uncategorized;

    return SectionCard(
      title: l10n.insightsByCategory,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            image: true,
            label: l10n.chartCategorySummary(
              largestName,
              money.format(largest.amount),
              percent(largest.amount),
            ),
            child: ExcludeSemantics(
              child: SizedBox(
                height: 200,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        centerSpaceRadius: 64,
                        sectionsSpace: 2,
                        startDegreeOffset: -90,
                        sections: [
                          for (final s in state.slices)
                            PieChartSectionData(
                              value: s.amount.minor.toDouble(),
                              color: colorOf(s),
                              radius: 28,
                              showTitle: false,
                              borderSide: BorderSide(color: surface, width: 0),
                            ),
                        ],
                      ),
                      duration: Motion.normal,
                    ),
                    if (state.totalExpense case final t?)
                      TotalText(
                        t,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.lg),
          for (final s in state.slices)
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.xs),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: colorOf(s),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: Text(
                        s.category?.name ?? l10n.uncategorized,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      l10n.percentOfTotal(percent(s.amount)),
                      style: Theme.of(context).textTheme.bodySmall?.tabular
                          .copyWith(color: context.ledgerColors.textMuted),
                    ),
                    const SizedBox(width: Space.md),
                    SizedBox(
                      width: 96,
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: AmountText(s.amount),
                      ),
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

class _MonthsCard extends StatelessWidget {
  const _MonthsCard(this.state);

  final InsightsState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final money = context.money;
    final colors = context.ledgerColors;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: colors.textMuted);
    final months = state.months;
    final top = months.fold(
      1,
      (m, b) => math.max(m, math.max(b.income.minor, b.expense.minor)),
    );
    final summary = [
      for (final b in months)
        l10n.chartMonthSummary(
          context.dates.month(b.month),
          money.format(b.income),
          money.format(b.expense),
        ),
    ].join(' ');

    return SectionCard(
      title: l10n.insightsSixMonths,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            image: true,
            label: summary,
            child: ExcludeSemantics(
              child: SizedBox(
                height: 180,
                child: BarChart(
                  BarChartData(
                    maxY: top * 1.1,
                    alignment: BarChartAlignment.spaceAround,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(enabled: false),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      topTitles: const AxisTitles(),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) => SideTitleWidget(
                            meta: meta,
                            child: Text(
                              context.dates.monthShort(
                                months[value.toInt()].month,
                              ),
                              style: muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                    barGroups: [
                      for (final (i, b) in months.indexed)
                        BarChartGroupData(
                          x: i,
                          barsSpace: 4,
                          barRods: [
                            BarChartRodData(
                              toY: b.income.minor.toDouble(),
                              color: colors.income,
                              width: 10,
                            ),
                            BarChartRodData(
                              toY: b.expense.minor.toDouble(),
                              color: colors.expense,
                              width: 10,
                            ),
                          ],
                        ),
                    ],
                  ),
                  duration: Motion.normal,
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          ExcludeSemantics(
            child: Row(
              children: [
                _Legend(color: colors.income, label: l10n.legendIncome),
                const SizedBox(width: Space.lg),
                _Legend(color: colors.expense, label: l10n.legendExpense),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard(this.state);

  final InsightsState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ledgerColors;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: colors.textMuted);
    final daily = state.daily;
    var maxIndex = 0;
    for (var i = 1; i < daily.length; i++) {
      if (daily[i].minor > daily[maxIndex].minor) maxIndex = i;
    }
    final m = state.month;
    final highest = daily.isEmpty ? null : daily[maxIndex];
    final labelDays = {1, 8, 15, 22, daily.length};

    return SectionCard(
      title: l10n.insightsDaily,
      child: Semantics(
        image: true,
        label: highest == null || highest.isZero
            ? l10n.emptyInsightsTitle
            : l10n.chartDailySummary(
                context.money.format(highest),
                context.dates.day(LocalDate(m.year, m.month, maxIndex + 1)),
              ),
        child: ExcludeSemantics(
          child: SizedBox(
            height: 140,
            child: BarChart(
              BarChartData(
                maxY: math.max(1, (highest?.minor ?? 0) * 1.1),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  topTitles: const AxisTitles(),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (value, meta) {
                        final day = value.toInt() + 1;
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            labelDays.contains(day) ? '$day' : '',
                            style: muted,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (final (i, d) in daily.indexed)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: d.minor.toDouble(),
                          color: i == maxIndex
                              ? colors.expense
                              : colors.expense.withValues(alpha: 0.55),
                          width: 6,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ],
                    ),
                ],
              ),
              duration: Motion.normal,
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: Space.sm),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
