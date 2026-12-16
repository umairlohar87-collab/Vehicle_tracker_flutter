import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../models/shared_vehicle.dart';
import '../../providers/refresh.dart';
import '../../repositories/shared_vehicle_repo.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';
import 'share_vehicle_form_screen.dart';

class SharedVehiclesScreen extends StatefulWidget {
  const SharedVehiclesScreen({super.key});

  @override
  State<SharedVehiclesScreen> createState() => _SharedVehiclesScreenState();
}

class _SharedVehiclesScreenState extends State<SharedVehiclesScreen> {
  final _repo = SharedVehicleRepo();
  List<SharedVehicle> _byMe = [];
  List<SharedVehicle> _withMe = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final shares = await _repo.load();
      if (!mounted) return;
      setState(() {
        _byMe = shares.byMe;
        _withMe = shares.withMe;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showSnack(context, apiErrorMessage(e), error: true);
    }
  }

  Future<void> _revoke(SharedVehicle s) async {
    final ok = await confirmDialog(
      context,
      title: 'Remove access?',
      message: '${s.sharedWithPhone} will no longer see ${s.vehicleName}.',
      confirmLabel: 'Remove',
    );
    if (!ok) return;
    try {
      await _repo.delete(s.id!);
    } catch (e) {
      if (mounted) showSnack(context, apiErrorMessage(e), error: true);
      return;
    }
    await _load();
    if (mounted) showSnack(context, 'Access removed');
  }

  Future<void> _leave(SharedVehicle s) async {
    final ok = await confirmDialog(
      context,
      title: 'Leave shared vehicle?',
      message: '${s.vehicleName} will be removed from your list.',
      confirmLabel: 'Leave',
    );
    if (!ok) return;
    try {
      await _repo.delete(s.id!);
    } catch (e) {
      if (mounted) showSnack(context, apiErrorMessage(e), error: true);
      return;
    }
    if (!mounted) return;
    await refreshAll(context);
    await _load();
    if (mounted) showSnack(context, 'You left ${s.vehicleName}');
  }

  Color _statusColor(String s) => switch (s) {
        'accepted' => AppColors.success,
        'rejected' => AppColors.danger,
        _ => AppColors.warning,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shared Vehicles')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final sent = await push<bool>(context, const ShareVehicleFormScreen());
          if (sent == true) _load();
        },
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Share'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                children: [
                  PageBody(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionHeader('Shared by me'),
                        if (_byMe.isEmpty)
                          const AppCard(
                            child: Text('You haven’t shared any vehicles yet.', style: TextStyle(color: AppColors.textSecondary)),
                          )
                        else
                          for (final s in _byMe) ...[
                            AppCard(
                              padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                              child: Row(
                                children: [
                                  const IconBubble(Icons.directions_car_outlined),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${s.vehicleName} · ${s.plate}', style: const TextStyle(fontWeight: FontWeight.w600)),
                                        Text(s.sharedWithPhone, style: const TextStyle(fontSize: 13)),
                                        const SizedBox(height: 4),
                                        Wrap(spacing: 6, children: [
                                          Badge2(capitalize(s.role)),
                                          Badge2(capitalize(s.status), color: _statusColor(s.status)),
                                        ]),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Remove access',
                                    icon: const Icon(Icons.person_remove_outlined, color: AppColors.danger),
                                    onPressed: () => _revoke(s),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                        const SizedBox(height: 8),
                        const SectionHeader('Shared with me'),
                        if (_withMe.isEmpty)
                          const AppCard(
                            child: Text('No vehicles have been shared with you.', style: TextStyle(color: AppColors.textSecondary)),
                          )
                        else
                          for (final s in _withMe) ...[
                            AppCard(
                              padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                              child: Row(
                                children: [
                                  const IconBubble(Icons.people_outline, color: AppColors.success),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${s.vehicleName} · ${s.plate}', style: const TextStyle(fontWeight: FontWeight.w600)),
                                        Text('From ${s.ownerName} · since ${dateLabel(s.createdAt)}',
                                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                        const SizedBox(height: 4),
                                        Badge2(capitalize(s.role)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Leave',
                                    icon: const Icon(Icons.logout, color: AppColors.danger),
                                    onPressed: () => _leave(s),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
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
