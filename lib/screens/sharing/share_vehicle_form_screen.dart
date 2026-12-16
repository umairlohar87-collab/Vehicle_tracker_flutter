import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:flutter/services.dart';

import '../../core/constants.dart';
import '../../core/phone.dart';
import '../../providers/auth_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../repositories/shared_vehicle_repo.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

class ShareVehicleFormScreen extends StatefulWidget {
  final String? vehicleId;
  const ShareVehicleFormScreen({super.key, this.vehicleId});

  @override
  State<ShareVehicleFormScreen> createState() => _ShareVehicleFormScreenState();
}

class _ShareVehicleFormScreenState extends State<ShareVehicleFormScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  String _role = kShareRoles.first;
  String? _vehicleId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final owned = context.read<VehicleProvider>().owned;
    _vehicleId = widget.vehicleId ?? (owned.length == 1 ? owned.first.id : null);
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final vehicle = context.read<VehicleProvider>().find(_vehicleId)!;
    final phone = normalizePkPhone(_phone.text)!;
    setState(() => _busy = true);
    try {
      // The backend notifies the recipient by push if they have the app.
      await SharedVehicleRepo().invite(vehicleId: vehicle.id!, phone: phone, role: _role);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, apiErrorMessage(e), error: true);
      return;
    }
    if (!mounted) return;
    showSnack(context, 'Invitation sent to $phone');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final owned = context.watch<VehicleProvider>().owned;
    final myPhone = context.read<AuthProvider>().user?.phone;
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
                    DropdownButtonFormField<String>(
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
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                      decoration: const InputDecoration(
                        labelText: 'Share with (phone)',
                        hintText: '3001234567',
                        prefixIcon: Icon(Icons.phone_outlined),
                        prefixText: '+92 ',
                      ),
                      validator: (v) {
                        final phone = normalizePkPhone(v ?? '');
                        if (phone == null) return 'Enter 10 digits, e.g. 3001234567';
                        if (phone == myPhone) return 'You can’t share with yourself';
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
