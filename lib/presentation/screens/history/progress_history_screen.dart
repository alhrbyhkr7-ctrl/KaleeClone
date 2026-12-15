import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/entities/meal_entry.dart';
import '../../state/app_controller.dart';

class ProgressHistoryScreen extends StatefulWidget {
  const ProgressHistoryScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ProgressHistoryScreen> createState() => _ProgressHistoryScreenState();
}

class _ProgressHistoryScreenState extends State<ProgressHistoryScreen> {
  bool _isMonthRange = false;

  Future<void> _showLogWeightDialog() async {
    final s = AppStrings.of(context);
    final weightCtrl = TextEditingController(
      text: widget.controller.profile.weightKg.toStringAsFixed(1),
    );
    final saved = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('log_weight')),
        content: TextField(
          controller: weightCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: s.t('enter_weight_kg')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(weightCtrl.text.trim());
              if (val != null && val > 20 && val < 350) {
                Navigator.of(ctx).pop(val);
              }
            },
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    weightCtrl.dispose();
    if (saved != null) {
      await widget.controller.logWeight(saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final daysCount = _isMonthRange ? 30 : 7;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final dayKeys = List<String>.generate(daysCount, (idx) {
      final d = today.subtract(Duration(days: daysCount - 1 - idx));
      return DateFormatter.toKey(d);
    });

    final grouped = <String, List<MealEntry>>{};
    for (final meal in widget.controller.historyMeals) {
      grouped.putIfAbsent(meal.dateKey, () => []).add(meal);
    }

    final dailyTotals = dayKeys.map((k) {
      final list = grouped[k] ?? const [];
      return list.fold<double>(0, (sum, m) => sum + m.calories);
    }).toList();

    final loggedDays = dailyTotals.where((v) => v > 0).length;
    final avgCalories = loggedDays == 0
        ? 0
        : (dailyTotals.reduce((a, b) => a + b) / loggedDays).round();

    final maxY = [
      widget.controller.targets.calories.toDouble() * 1.2,
      ...dailyTotals.map((e) => e * 1.15),
      2000.0,
    ].reduce((a, b) => a > b ? a : b);

    final weightLogs = widget.controller.weightLogs;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('progress_title')),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(s.t('range_week'))),
                ButtonSegment(value: true, label: Text(s.t('range_month'))),
              ],
              selected: {_isMonthRange},
              onSelectionChanged: (sel) {
                setState(() => _isMonthRange = sel.first);
              },
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: s.t('avg_calories'),
                  value: '$avgCalories ${s.t('kcal')}',
                  color: AppColors.calories,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: s.t('logged_days'),
                  value: '$loggedDays / $daysCount',
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('calorie_trend'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: BarChart(
                      BarChartData(
                        maxY: maxY,
                        gridData: const FlGridData(
                          show: true,
                          drawVerticalLine: false,
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 42,
                              getTitlesWidget: (val, meta) => Text(
                                '${val.round()}',
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (val, meta) {
                                final idx = val.toInt();
                                if (idx < 0 || idx >= dayKeys.length) {
                                  return const SizedBox.shrink();
                                }
                                if (_isMonthRange && idx % 5 != 0) {
                                  return const SizedBox.shrink();
                                }
                                final dt = DateFormatter.fromKey(dayKeys[idx]);
                                return SideTitleWidget(
                                  axisSide: meta.axisSide,
                                  child: Text(
                                    _isMonthRange
                                        ? '${dt.day}'
                                        : DateFormatter.shortWeekday(
                                            dt,
                                            widget.controller.localeCode,
                                          ),
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(dayKeys.length, (i) {
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: dailyTotals[i],
                                width: _isMonthRange ? 6 : 16,
                                color: dailyTotals[i] >
                                        widget.controller.targets.calories
                                    ? AppColors.protein
                                    : AppColors.calories,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        s.t('weight_tracker'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _showLogWeightDialog,
                        icon: const Icon(Icons.add),
                        label: Text(s.t('log_weight')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (weightLogs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        s.t('no_weight_logs'),
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      height: 170,
                      child: LineChart(
                        LineChartData(
                          gridData: const FlGridData(
                            show: true,
                            drawVerticalLine: false,
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: const FlTitlesData(
                            topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          lineBarsData: [
                            LineChartBarData(
                              spots: List.generate(
                                weightLogs.length,
                                (i) => FlSpot(
                                  i.toDouble(),
                                  weightLogs[i].weightKg,
                                ),
                              ),
                              isCurved: true,
                              color: AppColors.primary,
                              barWidth: 3,
                              dotData: const FlDotData(show: true),
                              belowBarData: BarAreaData(
                                show: true,
                                color:
                                    AppColors.primary.withValues(alpha: 0.14),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            s.t('past_days_log'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          for (final key in dayKeys.reversed)
            if ((grouped[key] ?? const []).isNotEmpty)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(
                    DateFormatter.monthDay(
                      DateFormatter.fromKey(key),
                      widget.controller.localeCode,
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${grouped[key]!.length} ${s.t('meals_word')}',
                  ),
                  trailing: Text(
                    '${grouped[key]!.fold<double>(0, (sum, m) => sum + m.calories).round()} ${s.t('kcal')}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.calories,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.color,
  });

  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
