import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../models/fleet_models.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  DashboardResponse? _data;
  int? _maintenanceCostCents;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    setState(() {
      if (_data == null) _loading = true;
      _error = null;
    });

    try {
      final dashJson = await api.get('/api/v1/dashboard');
      final dash = DashboardResponse.fromJson(dashJson);

      int? totalCostCents;
      try {
        final maintJson = await api.get('/api/v1/maintenance');
        final records = ((maintJson['records'] as List<dynamic>?) ?? const [])
            .map((e) => MaintenanceRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        totalCostCents = records.fold<int>(
          0,
          (sum, r) => sum + (r.costCents ?? 0),
        );
      } catch (_) {
        // Ignore if role cannot read maintenance or offline.
      }

      if (!mounted) return;
      setState(() {
        _data = dash;
        _maintenanceCostCents = totalCostCents;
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
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    if (_loading && _data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _data == null) {
      return ErrorRetryView(message: _error!, onRetry: _load);
    }

    final d = _data;
    if (d == null) {
      return ErrorRetryView(message: 'Unable to load dashboard.', onRetry: _load);
    }

    final s = d.summary;
    final trendKm = d.trend.fold<double>(0, (sum, p) => sum + p.km);
    final trendTrips = d.trend.fold<int>(0, (sum, p) => sum + p.trips);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (auth.user != null) ...[
            Text(
              'Welcome, ${auth.user!.displayName}',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              auth.user!.org.name,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
          ],
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.45,
            children: [
              StatCard(
                label: 'Vehicles',
                value: '${s.vehicles}',
                icon: Icons.directions_car_outlined,
                hint: '${s.devices} trackers',
              ),
              StatCard(
                label: 'Online',
                value: '${s.onlineDevices}',
                icon: Icons.sensors,
                toneColor: s.onlineDevices > 0 ? AppColors.success : null,
                hint: 'of ${s.devices} trackers',
              ),
              StatCard(
                label: 'Open alerts',
                value: '${s.openAlerts}',
                icon: Icons.notifications_active_outlined,
                toneColor: s.openAlerts > 0 ? AppColors.danger : null,
                hint: 'unacknowledged',
              ),
              StatCard(
                label: _maintenanceCostCents != null ? 'Maint. cost' : 'Active trips',
                value: _maintenanceCostCents != null
                    ? Formatters.moneyCents(_maintenanceCostCents)
                    : '${s.activeTrips}',
                icon: _maintenanceCostCents != null
                    ? Icons.attach_money
                    : Icons.route_outlined,
                hint: _maintenanceCostCents != null
                    ? '${s.activeTrips} active trips'
                    : 'on the road',
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (d.trend.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Distance (last 14 days)',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${trendKm.toStringAsFixed(0)} km · $trendTrips trips',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                child: SizedBox(
                  height: 160,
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
                              if (idx < 0 || idx >= d.trend.length) {
                                return const SizedBox.shrink();
                              }
                              if (idx != 0 &&
                                  idx != d.trend.length - 1 &&
                                  idx != d.trend.length ~/ 2) {
                                return const SizedBox.shrink();
                              }
                              final raw = d.trend[idx].day;
                              final label = raw.length >= 10
                                  ? raw.substring(5).replaceAll('-', '/')
                                  : raw;
                              return Text(label, style: const TextStyle(fontSize: 10));
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (int i = 0; i < d.trend.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: d.trend[i].km,
                                color: theme.colorScheme.primary,
                                width: 10,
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
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent alerts',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              TextButton(
                onPressed: () => context.pushNamed(AppRoutes.notifications),
                child: const Text('View all'),
              ),
            ],
          ),
          Card(
            child: d.recentAlerts.isEmpty
                ? const EmptyStateView(
                    icon: Icons.check_circle_outline,
                    title: 'All quiet',
                    subtitle: 'No recent alerts recorded.',
                  )
                : Column(
                    children: [
                      for (int i = 0; i < d.recentAlerts.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        AlertListTile(
                          alert: d.recentAlerts[i],
                          onTap: () => context.pushNamed(AppRoutes.notifications),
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
