import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../core/format.dart';
import '../core/theme.dart';
import 'common_widgets.dart';

/// A labelled data point for line/bar charts.
typedef ChartPoint = (String label, double value);

class ChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final double height;
  final Widget? trailing;

  const ChartCard({super.key, required this.title, this.subtitle, required this.child, this.height = 220, this.trailing});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    if (subtitle != null)
                      Text(subtitle!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(height: height, child: child),
        ],
      ),
    );
  }
}

class _NoData extends StatelessWidget {
  const _NoData();
  @override
  Widget build(BuildContext context) => const Center(
        child: Text('Not enough data yet', style: TextStyle(color: AppColors.textSecondary)),
      );
}

double _niceMax(double max) {
  if (max <= 0) return 1;
  final exp = math.pow(10, (math.log(max) / math.ln10).floor()).toDouble();
  final f = max / exp;
  final nice = f <= 1 ? 1 : f <= 2 ? 2 : f <= 5 ? 5 : 10;
  return nice * exp;
}

String _axis(double v) {
  if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(v % 1000000 == 0 ? 0 : 1)}M';
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(v % 1000 == 0 ? 0 : 1)}k';
  return v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1);
}

FlTitlesData _titles(List<ChartPoint> points, double interval, {int labelEvery = 1}) {
  return FlTitlesData(
    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 40,
        interval: interval,
        getTitlesWidget: (v, meta) => SideTitleWidget(
          meta: meta,
          child: Text(_axis(v), style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
        ),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 26,
        interval: 1,
        getTitlesWidget: (v, meta) {
          final i = v.round();
          if (i < 0 || i >= points.length || v != i.toDouble() || i % labelEvery != 0) {
            return const SizedBox.shrink();
          }
          return SideTitleWidget(
            meta: meta,
            child: Text(points[i].$1, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
          );
        },
      ),
    ),
  );
}

FlGridData _grid(double interval) => FlGridData(
      drawVerticalLine: false,
      horizontalInterval: interval,
      getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1),
    );

class SimpleLineChart extends StatelessWidget {
  final List<ChartPoint> points;
  final Color color;
  final String Function(double) format;
  final int labelEvery;

  const SimpleLineChart({super.key, required this.points, this.color = AppColors.primary, this.format = money, this.labelEvery = 1});

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return const _NoData();
    final maxY = _niceMax(points.map((p) => p.$2).reduce(math.max) * 1.1);
    final interval = maxY / 4;
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY,
        minX: 0,
        maxX: (points.length - 1).toDouble(),
        gridData: _grid(interval),
        borderData: FlBorderData(show: false),
        titlesData: _titles(points, interval, labelEvery: labelEvery),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.text,
            getTooltipItems: (spots) => spots
                .map((s) => LineTooltipItem(
                      '${points[s.x.round()].$1}\n${format(s.y)}',
                      const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                    ))
                .toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].$2)],
            isCurved: true,
            preventCurveOverShooting: true,
            color: color,
            barWidth: 3,
            dotData: FlDotData(
              getDotPainter: (_, _, _, _) => FlDotCirclePainter(radius: 3.5, color: Colors.white, strokeWidth: 2, strokeColor: color),
            ),
            belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.10)),
          ),
        ],
      ),
    );
  }
}

class SimpleBarChart extends StatelessWidget {
  final List<ChartPoint> points;
  final Color color;
  final String Function(double) format;
  final int labelEvery;
  final double? barWidth;

  const SimpleBarChart({
    super.key,
    required this.points,
    this.color = AppColors.primary,
    this.format = money,
    this.labelEvery = 1,
    this.barWidth,
  });

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty || points.every((p) => p.$2 == 0)) return const _NoData();
    final maxY = _niceMax(points.map((p) => p.$2).reduce(math.max) * 1.1);
    final interval = maxY / 4;
    return LayoutBuilder(builder: (context, c) {
      final width = barWidth ?? ((c.maxWidth - 50) / points.length * 0.55).clamp(3.0, 28.0);
      return BarChart(
        BarChartData(
          maxY: maxY,
          gridData: _grid(interval),
          borderData: FlBorderData(show: false),
          titlesData: _titles(points, interval, labelEvery: labelEvery),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.text,
              getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                '${points[group.x].$1}\n${format(rod.toY)}',
                const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < points.length; i++)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: points[i].$2,
                  color: color,
                  width: width,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ]),
          ],
        ),
      );
    });
  }
}

/// Pie chart of amounts by expense category, with a legend.
class CategoryPie extends StatefulWidget {
  final Map<String, double> data;
  const CategoryPie({super.key, required this.data});

  @override
  State<CategoryPie> createState() => _CategoryPieState();
}

class _CategoryPieState extends State<CategoryPie> {
  int _touched = -1;

  static Color colorFor(String category) {
    final i = kExpenseCategories.indexOf(category);
    return AppColors.chart[(i < 0 ? kExpenseCategories.length - 1 : i) % AppColors.chart.length];
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.data.entries.where((e) => e.value > 0).toList();
    if (entries.isEmpty) return const _NoData();
    final total = entries.fold(0.0, (s, e) => s + e.value);
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 36,
              sectionsSpace: 2,
              pieTouchData: PieTouchData(
                touchCallback: (event, resp) => setState(() {
                  _touched = (!event.isInterestedForInteractions || resp?.touchedSection == null)
                      ? -1
                      : resp!.touchedSection!.touchedSectionIndex;
                }),
              ),
              sections: [
                for (var i = 0; i < entries.length; i++)
                  PieChartSectionData(
                    value: entries[i].value,
                    color: colorFor(entries[i].key),
                    radius: i == _touched ? 60 : 52,
                    title: entries[i].value / total >= 0.08
                        ? '${(entries[i].value / total * 100).round()}%'
                        : '',
                    titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 4,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: colorFor(e.key), borderRadius: BorderRadius.circular(3)),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(capitalize(e.key),
                            style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
                      ),
                      Text(moneyShort(e.value), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

Color categoryColor(String category) => _CategoryPieState.colorFor(category);
