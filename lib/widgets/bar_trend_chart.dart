import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../utils/format.dart';

/// Mahine-war bar chart (units ya rupees). Aakhri bar (current month) highlight.
class BarTrendChart extends StatelessWidget {
  final List<String> labels; // YYYY-MM
  final List<double> values;
  final String Function(double) valueText;

  const BarTrendChart({
    super.key,
    required this.labels,
    required this.values,
    required this.valueText,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxValue = values.fold<double>(0, (a, b) => b > a ? b : a);

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: maxValue <= 0 ? 1 : maxValue * 1.2,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            topTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 34,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= labels.length) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: 4,
                    child: Text(
                      formatMonth(labels[i], short: true),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 10, height: 1.1),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => scheme.inverseSurface,
              getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                  BarTooltipItem(
                valueText(rod.toY),
                TextStyle(
                  color: scheme.onInverseSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < values.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: values[i],
                    width: values.length > 8 ? 10 : 16,
                    borderRadius: BorderRadius.circular(4),
                    color: i == values.length - 1
                        ? scheme.primary
                        : scheme.primary.withValues(alpha: 0.35),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
