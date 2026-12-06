import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/fleet_models.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

/// Fleet analysis screen using `fl_chart` PieChart and BarChart backed by `/api/v1/reports`.
class AnalysisTab extends StatefulWidget {
  const AnalysisTab({super.key});

  @override
  State<AnalysisTab> createState() => _AnalysisTabState();
}

class _AnalysisTabState extends State<AnalysisTab> {
  int _days = 30;
  ReportResponse? _report;
  bool _loading = true;
  String? _error;

  static const _piePalette = [
    AppColors.info,
    AppColors.warning,
    AppColors.danger,
    AppColors.success,
    Color(0xFF7C3AED),
    Color(0xFF0891B2),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    setState(() {
      if (_report == null) _loading = true;
      _error = null;
    });
    try {
      final json = await api.get('/api/v1/reports?days=$_days');
      final rep = ReportResponse.fromJson(json);
      if (!mounted) return;
      setState(() {
        _report = rep;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading && _report == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _report == null) {
      return ErrorRetryView(message: _error!, onRetry: _load);
    }

    final r = _report;
    if (r == null) {
      return ErrorRetryView(message: 'No report data.', onRetry: _load);
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 7, label: Text('7 days')),
              ButtonSegment(value: 30, label: Text('30 days')),
              ButtonSegment(value: 90, label: Text('90 days')),
            ],
            selected: {_days},
            onSelectionChanged: (v) {
              setState(() => _days = v.first);
              _load();
            },
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.5,
            children: [
              StatCard(
                label: 'Distance',
                value: Formatters.distance(r.totalDistanceM),
                icon: Icons.timeline,
              ),
              StatCard(
                label: 'Trips',
                value: '${r.totalTrips}',
                icon: Icons.route_outlined,
              ),
              StatCard(
                label: 'Driving time',
                value: Formatters.duration(r.totalDurationS),
                icon: Icons.schedule,
              ),
              StatCard(
                label: 'Idle time',
                value: Formatters.duration(r.totalIdleTimeS),
                icon: Icons.hourglass_empty,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Distance per day (km)',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
              child: r.perDay.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.bar_chart,
                      title: 'No daily activity',
                    )
                  : SizedBox(
                      height: 180,
                      child: BarChart(
                        BarChartData(
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 22,
                                getTitlesWidget: (val, meta) {
                                  final idx = val.toInt();
                                  if (idx < 0 || idx >= r.perDay.length) {
                                    return const SizedBox.shrink();
                                  }
                                  if (idx != 0 &&
                                      idx != r.perDay.length - 1 &&
                                      idx != r.perDay.length ~/ 2) {
                                    return const SizedBox.shrink();
                                  }
                                  final raw = r.perDay[idx].day;
                                  final label = raw.length >= 10
                                      ? raw.substring(5).replaceAll('-', '/')
                                      : raw;
                                  return Text(label, style: const TextStyle(fontSize: 10));
                                },
                              ),
                            ),
                          ),
                          barGroups: [
                            for (int i = 0; i < r.perDay.length; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: r.perDay[i].distanceM / 1000.0,
                                    color: theme.colorScheme.primary,
                                    width: r.perDay.length > 20 ? 6 : 12,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Alerts by type',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: r.alertsByKind.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.pie_chart_outline,
                      title: 'No alerts in this period',
                    )
                  : Column(
                      children: [
                        SizedBox(
                          height: 180,
                          child: PieChart(
                            PieChartData(
                              sectionsSpace: 2,
                              centerSpaceRadius: 34,
                              sections: [
                                for (int i = 0; i < r.alertsByKind.length; i++)
                                  PieChartSectionData(
                                    value: r.alertsByKind[i].count.toDouble(),
                                    title: '${r.alertsByKind[i].count}',
                                    radius: 52,
                                    color: _piePalette[i % _piePalette.length],
                                    titleStyle: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          children: [
                            for (int i = 0; i < r.alertsByKind.length; i++)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: _piePalette[i % _piePalette.length],
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${Formatters.humanize(r.alertsByKind[i].kind)} (${r.alertsByKind[i].count})',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Distance per vehicle',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: r.perVehicle.isEmpty
                ? const EmptyStateView(
                    icon: Icons.directions_car_outlined,
                    title: 'No vehicle trips in this period',
                  )
                : Column(
                    children: [
                      for (int i = 0; i < r.perVehicle.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          title: Text(r.perVehicle[i].plate),
                          subtitle: Text('${r.perVehicle[i].trips} trips'),
                          trailing: Text(
                            Formatters.distance(r.perVehicle[i].distanceM),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
