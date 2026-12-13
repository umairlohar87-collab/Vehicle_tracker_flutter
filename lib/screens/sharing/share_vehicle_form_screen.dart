import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../models/app_notification.dart';
import '../../models/shared_vehicle.dart';
import '../../providers/auth_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../repositories/notification_repo.dart';
import '../../repositories/shared_vehicle_repo.dart';
import '../../repositories/user_repo.dart';
import '../../widgets/common_widgets.dart';

class ShareVehicleFormScreen extends StatefulWidget {
  final int? vehicleId;
  const ShareVehicleFormScreen({super.key, this.vehicleId});

  @override
  State<ShareVehicleFormScreen> createState() => _ShareVehicleFormScreenState();
}

class _ShareVehicleFormScreenState extends State<ShareVehicleFormScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  String _role = kShareRoles.first;
  int? _vehicleId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final owned = context.read<VehicleProvider>().owned;
    _vehicleId = widget.vehicleId ?? (owned.length == 1 ? owned.first.id : null);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final user = context.read<AuthProvider>().user!;
    final vehicle = context.read<VehicleProvider>().find(_vehicleId)!;
    final email = _email.text.trim().toLowerCase();
    final repo = SharedVehicleRepo();
    setState(() => _busy = true);
    if (await repo.existsActive(vehicle.id!, email)) {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, 'This vehicle is already shared with $email', error: true);
      return;
    }
    await repo.insert(SharedVehicle(
      vehicleId: vehicle.id!,
      ownerId: user.id,
      sharedWithEmail: email,
      role: _role,
      status: 'pending',
      createdAt: DateTime.now(),
    ));
    // If the recipient has an account on this device, notify them in-app.
    final recipient = await UserRepo().findByEmail(email);
    if (recipient != null) {
      await NotificationRepo().insert(AppNotification(
        userId: recipient.id,
        title: 'Vehicle shared with you',
        body: '${user.name} invited you to ${vehicle.name} (${vehicle.plate}) as $_role.',
        createdAt: DateTime.now(),
      ));
    }
    if (!mounted) return;
    showSnack(context, 'Invitation sent to $email');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final owned = context.watch<VehicleProvider>().owned;
    final myEmail = context.read<AuthProvider>().user?.email.toLowerCase();
    return Scaffold(
      appBar: AppBar(title: const Text('Share vehicle')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            PageBody(
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: owned.any((v) => v.id == _vehicleId) ? _vehicleId : null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Vehicle', prefixIcon: Icon(Icons.directions_car_outlined)),
                      validator: (v) => v == null ? 'Select a vehicle' : null,
                      items: [
                        for (final v in owned) DropdownMenuItem(value: v.id, child: Text('${v.name} · ${v.plate}')),
                      ],
                      onChanged: (v) => setState(() => _vehicleId = v),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Share with (email)', prefixIcon: Icon(Icons.mail_outline)),
                      validator: (v) {
                        if (!AuthProvider.isValidEmail(v ?? '')) return 'Enter a valid email';
                        if (v!.trim().toLowerCase() == myEmail) return 'You can’t share with yourself';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _role,
                      decoration: const InputDecoration(labelText: 'Role', prefixIcon: Icon(Icons.badge_outlined)),
                      items: const [
                        DropdownMenuItem(value: 'viewer', child: Text('Viewer — can view only')),
                        DropdownMenuItem(value: 'editor', child: Text('Editor — can add logs & edit')),
                      ],
                      onChanged: (v) => setState(() => _role = v ?? _role),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(onPressed: _busy ? null : _save, child: const Text('Send invitation')),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
