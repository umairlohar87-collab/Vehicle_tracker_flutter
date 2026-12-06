import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/routes.dart';
import '../../models/fleet_models.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

/// Displays trip history from `GET /api/v1/trips` (closest backend equivalent to Top History).
class TopHistoryScreen extends StatefulWidget {
  const TopHistoryScreen({super.key});

  @override
  State<TopHistoryScreen> createState() => _TopHistoryScreenState();
}

class _TopHistoryScreenState extends State<TopHistoryScreen> {
  List<TripItem> _trips = const [];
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
      if (_trips.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final json = await api.get('/api/v1/trips');
      final list = ((json['trips'] as List<dynamic>?) ?? const [])
          .map((e) => TripItem.fromJson(e as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _trips = list;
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
    return Scaffold(
      appBar: AppBar(title: const Text('Top History')),
      body: _loading && _trips.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _trips.isEmpty
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: _trips.isEmpty
                            ? const EmptyStateView(
                                icon: Icons.history,
                                title: 'No trip history yet',
                              )
                            : Column(
                                children: [
                                  for (int i = 0; i < _trips.length; i++) ...[
                                    if (i > 0) const Divider(height: 1),
                                    ListTile(
                                      leading: const Icon(Icons.route_outlined),
                                      title: Text(
                                        '${_trips[i].vehicle.plate} · ${Formatters.distance(_trips[i].distanceM)}',
                                      ),
                                      subtitle: Text(
                                        '${Formatters.dateTime(_trips[i].startTs)} · ${Formatters.duration(_trips[i].durationS)}',
                                      ),
                                      trailing: const Icon(Icons.chevron_right),
                                      onTap: () => context.pushNamed(
                                        AppRoutes.tripDetail,
                                        pathParameters: {'id': _trips[i].id},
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
