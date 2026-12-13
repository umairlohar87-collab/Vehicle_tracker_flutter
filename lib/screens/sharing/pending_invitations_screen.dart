import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/shared_vehicle.dart';
import '../../providers/auth_provider.dart';
import '../../providers/refresh.dart';
import '../../repositories/shared_vehicle_repo.dart';
import '../../widgets/common_widgets.dart';

class PendingInvitationsScreen extends StatefulWidget {
  const PendingInvitationsScreen({super.key});

  @override
  State<PendingInvitationsScreen> createState() => _PendingInvitationsScreenState();
}

class _PendingInvitationsScreenState extends State<PendingInvitationsScreen> {
  final _repo = SharedVehicleRepo();
  List<SharedVehicle>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final email = context.read<AuthProvider>().user!.email;
    final items = await _repo.pendingFor(email);
    if (mounted) setState(() => _items = items);
  }

  Future<void> _respond(SharedVehicle s, bool accept) async {
    await _repo.setStatus(s.id!, accept ? 'accepted' : 'rejected');
    if (!mounted) return;
    await refreshAll(context); // accepted vehicles appear in the Vehicle tab
    await _load();
    if (mounted) {
      showSnack(context, accept ? '${s.vehicleName} added to your vehicles' : 'Invitation declined');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: const Text('Pending Invitations')),
      body: items == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: items.isEmpty
                  ? ListView(children: const [
                      EmptyState(
                        icon: Icons.mail_outline,
                        title: 'No pending invitations',
                        message: 'When someone shares a vehicle with your email, it shows up here.',
                      ),
                    ])
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final s = items[i];
                        return PageBody(
                          child: AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    const IconBubble(Icons.directions_car_outlined),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('${s.vehicleName} · ${s.plate}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                          Text('${s.ownerName} invited you as ${capitalize(s.role)}',
                                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                                          Text(relativeTime(s.createdAt),
                                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _respond(s, false),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.danger,
                                          side: const BorderSide(color: AppColors.danger),
                                          minimumSize: const Size.fromHeight(42),
                                        ),
                                        child: const Text('Reject'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: () => _respond(s, true),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AppColors.success,
                                          minimumSize: const Size.fromHeight(42),
                                        ),
                                        child: const Text('Accept'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
