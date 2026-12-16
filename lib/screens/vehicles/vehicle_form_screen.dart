import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../models/vehicle.dart';
import '../../providers/auth_provider.dart';
import '../../providers/refresh.dart';
import '../../providers/vehicle_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

/// Add (vehicle == null) or edit a vehicle.
class VehicleFormScreen extends StatefulWidget {
  final Vehicle? vehicle;
  const VehicleFormScreen({super.key, this.vehicle});

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _make = TextEditingController(text: widget.vehicle?.make);
  late final _model = TextEditingController(text: widget.vehicle?.model);
  late final _year = TextEditingController(text: widget.vehicle?.year.toString());
  late final _plate = TextEditingController(text: widget.vehicle?.plate);
  late final _odometer = TextEditingController(text: widget.vehicle?.odometer.toStringAsFixed(0));
  late String _fuel = widget.vehicle?.fuelType ?? kFuelTypes.first;
  bool _busy = false;

  bool get _editing => widget.vehicle != null;

  @override
  void dispose() {
    for (final c in [_make, _model, _year, _plate, _odometer]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final user = context.read<AuthProvider>().user!;
    final vp = context.read<VehicleProvider>();
    final old = widget.vehicle;
    final v = Vehicle(
      id: old?.id,
      userId: old?.userId ?? user.id,
      make: _make.text.trim(),
      model: _model.text.trim(),
      year: int.parse(_year.text.trim()),
      plate: _plate.text.trim().toUpperCase(),
      fuelType: _fuel,
      odometer: double.parse(_odometer.text.trim()),
      theftAlertEnabled: old?.theftAlertEnabled ?? false,
      createdAt: old?.createdAt ?? DateTime.now(),
    );
    try {
      if (_editing) {
        await vp.update(v);
      } else {
        await vp.add(v);
      }
      if (!mounted) return;
      await refreshAll(context);
      if (!mounted) return;
      showSnack(context, _editing ? 'Vehicle updated' : 'Vehicle added');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, 'Could not save vehicle: ${apiErrorMessage(e)}', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxYear = DateTime.now().year + 1;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit vehicle' : 'Add vehicle')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            PageBody(
              child: AppCard(
                child: Column(
                  children: [
                    TextFormField(
                      controller: _make,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Make', hintText: 'e.g. Toyota'),
                      validator: (v) => requiredText(v, 'Make'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _model,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Model', hintText: 'e.g. Corolla'),
                      validator: (v) => requiredText(v, 'Model'),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _year,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                            decoration: const InputDecoration(labelText: 'Year'),
                            validator: (v) {
                              final y = int.tryParse(v ?? '');
                              if (y == null || y < 1950 || y > maxYear) return '1950–$maxYear';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _plate,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(labelText: 'Plate'),
                            validator: (v) => requiredText(v, 'Plate'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _fuel,
                      decoration: const InputDecoration(labelText: 'Fuel type'),
                      items: [for (final f in kFuelTypes) DropdownMenuItem(value: f, child: Text(f))],
                      onChanged: (v) => setState(() => _fuel = v ?? _fuel),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _odometer,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Odometer', suffixText: 'km'),
                      validator: (v) {
                        final n = double.tryParse((v ?? '').trim());
                        if (n == null || n < 0) return 'Enter a valid reading';
                        return null;
                      },
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: _busy ? null : _save,
                      child: Text(_editing ? 'Save changes' : 'Add vehicle'),
                    ),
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
