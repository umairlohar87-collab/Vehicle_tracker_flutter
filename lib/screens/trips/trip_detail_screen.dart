import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/fleet_models.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

class TripDetailScreen extends StatefulWidget {
  final String tripId;

  const TripDetailScreen({super.key, required this.tripId});

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  TripItem? _trip;
  List<TrackPoint> _path = const [];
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
      if (_trip == null) _loading = true;
      _error = null;
    });
    try {
      final json = await api.get('/api/v1/trips/${widget.tripId}');
      final trip = TripItem.fromJson(
        (json['trip'] as Map<String, dynamic>?) ?? const {},
      );
      final pts = ((json['path'] as List<dynamic>?) ?? const [])
          .map((e) => TrackPoint.fromJson(e as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _trip = trip;
        _path = pts;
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
    final t = _trip;
    final theme = Theme.of(context);
    final speedPts = _path.where((p) => p.speed != null).toList();

    return Scaffold(
      appBar: AppBar(title: Text(t != null ? 'Trip · ${t.vehicle.plate}' : 'Trip')),
      body: _loading && t == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && t == null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : t == null
                  ? ErrorRetryView(message: 'Trip not found.', onRetry: _load)
                  : ListView(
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
                              label: 'Distance',
                              value: Formatters.distance(t.distanceM),
                              icon: Icons.timeline,
                            ),
                            StatCard(
                              label: 'Duration',
                              value: Formatters.duration(t.durationS),
                              icon: Icons.schedule,
                            ),
                            StatCard(
                              label: 'Max speed',
                              value: Formatters.speed(t.maxSpeed),
                              icon: Icons.speed,
                            ),
                            StatCard(
                              label: 'Avg speed',
                              value: Formatters.speed(t.avgSpeed),
                              icon: Icons.analytics_outlined,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Card(
                          child: Column(
                            children: [
                              ListTile(
                                dense: true,
                                title: const Text('Started'),
                                trailing: Text(Formatters.dateTime(t.startTs)),
                              ),
                              const Divider(height: 1),
                              ListTile(
                                dense: true,
                                title: const Text('Ended'),
                                trailing: Text(
                                  t.endTs != null
                                      ? Formatters.dateTime(t.endTs)
                                      : 'In progress',
                                ),
                              ),
                              if (t.startAddress != null) ...[
                                const Divider(height: 1),
                                ListTile(
                                  dense: true,
                                  title: const Text('From'),
                                  subtitle: Text(t.startAddress!),
                                ),
                              ],
                              if (t.endAddress != null) ...[
                                const Divider(height: 1),
                                ListTile(
                                  dense: true,
                                  title: const Text('To'),
                                  subtitle: Text(t.endAddress!),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (speedPts.length > 1) ...[
                          const SizedBox(height: 18),
                          Text(
                            'Speed profile (km/h)',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: SizedBox(
                                height: 140,
                                child: BarChart(
                                  BarChartData(
                                    gridData: const FlGridData(show: false),
                                    borderData: FlBorderData(show: false),
                                    titlesData: const FlTitlesData(show: false),
                                    barGroups: [
                                      for (int i = 0; i < speedPts.length; i++)
                                        BarChartGroupData(
                                          x: i,
                                          barRods: [
                                            BarChartRodData(
                                              toY: speedPts[i].speed ?? 0,
                                              color: theme.colorScheme.primary,
                                              width: 4,
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
    );
  }
}
