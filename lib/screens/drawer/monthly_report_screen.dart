import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/fleet_models.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

/// 30-day fleet report screen backed by `GET /api/v1/reports?days=30`.
class MonthlyReportScreen extends StatefulWidget {
  const MonthlyReportScreen({super.key});

  @override
  State<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends State<MonthlyReportScreen> {
  ReportResponse? _report;
  bool _loading = true;
  String? _error;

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
      final json = await api.get('/api/v1/reports?days=30');
      final rep = ReportResponse.fromJson(json);
      if (!mounted) return;
      setState(() {
        _report = rep;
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
    final r = _report;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Monthly Report')),
      body: _loading && r == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && r == null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : r == null
                  ? ErrorRetryView(message: 'No report data.', onRetry: _load)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 1.5,
                            children: [
                              StatCard(
                                label: '30-day distance',
                                value: Formatters.distance(r.totalDistanceM),
                                icon: Icons.timeline,
                              ),
                              StatCard(
                                label: 'Trips',
                                value: '${r.totalTrips}',
                                icon: Icons.route_outlined,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (r.perDay.isNotEmpty) ...[
                            Text(
                              'Daily distance (km)',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: SizedBox(
                                  height: 160,
                                  child: BarChart(
                                    BarChartData(
                                      gridData: const FlGridData(show: false),
                                      borderData: FlBorderData(show: false),
                                      titlesData: const FlTitlesData(show: false),
                                      barGroups: [
                                        for (int i = 0; i < r.perDay.length; i++)
                                          BarChartGroupData(
                                            x: i,
                                            barRods: [
                                              BarChartRodData(
                                                toY: r.perDay[i].distanceM / 1000.0,
                                                color: theme.colorScheme.primary,
                                                width: 6,
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          Text(
                            'Vehicle breakdown',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: r.perVehicle.isEmpty
                                ? const EmptyStateView(
                                    icon: Icons.directions_car_outlined,
                                    title: 'No vehicle activity this month',
                                  )
                                : Column(
                                    children: [
                                      for (int i = 0; i < r.perVehicle.length; i++) ...[
                                        if (i > 0) const Divider(height: 1),
                                        ListTile(
                                          title: Text(r.perVehicle[i].plate),
                                          subtitle: Text(
                                            '${r.perVehicle[i].trips} trips · max ${Formatters.speed(r.perVehicle[i].maxSpeed)}',
                                          ),
                                          trailing: Text(
                                            Formatters.distance(
                                              r.perVehicle[i].distanceM,
                                            ),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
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
