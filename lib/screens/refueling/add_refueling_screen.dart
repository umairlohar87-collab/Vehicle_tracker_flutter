import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/refueling.dart';
import '../../providers/refresh.dart';
import '../../providers/refueling_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/vehicle_selector.dart';

class AddRefuelingScreen extends StatefulWidget {
  final String? vehicleId;
  const AddRefuelingScreen({super.key, this.vehicleId});

  @override
  State<AddRefuelingScreen> createState() => _AddRefuelingScreenState();
}

class _AddRefuelingScreenState extends State<AddRefuelingScreen> {
  final _form = GlobalKey<FormState>();
  final _liters = TextEditingController();
  final _price = TextEditingController();
  final _odometer = TextEditingController();
  final _station = TextEditingController();
  DateTime _date = DateTime.now();
  String? _vehicleId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final editable = context.read<VehicleProvider>().vehicles.where((v) => v.canEdit).toList();
    _vehicleId = widget.vehicleId ?? (editable.length == 1 ? editable.first.id : null);
    _liters.addListener(_recalc);
    _price.addListener(_recalc);
  }

  void _recalc() => setState(() {});

  double? get _total {
    final l = double.tryParse(_liters.text.trim());
    final p = double.tryParse(_price.text.trim());
    if (l == null || p == null) return null;
    return double.parse((l * p).toStringAsFixed(2));
  }

  @override
  void dispose() {
    for (final c in [_liters, _price, _odometer, _station]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final r = Refueling(
      vehicleId: _vehicleId!,
      date: DateTime(_date.year, _date.month, _date.day, DateTime.now().hour, DateTime.now().minute),
      liters: double.parse(_liters.text.trim()),
      pricePerLiter: double.parse(_price.text.trim()),
      totalCost: _total!,
      odometer: double.parse(_odometer.text.trim()),
      station: _station.text.trim(),
    );
    try {
      await context.read<RefuelingProvider>().add(r);
      if (!mounted) return;
      await refreshAll(context); // vehicle odometer may have increased
      if (!mounted) return;
      showSnack(context, 'Refueling saved');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, apiErrorMessage(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = context.watch<VehicleProvider>().find(_vehicleId);
    final total = _total;
    return Scaffold(
      appBar: AppBar(title: const Text('Add Refueling')),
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
                    VehicleSelector(
                      value: _vehicleId,
                      editableOnly: true,
                      onChanged: (v) => setState(() => _vehicleId = v),
                    ),
                    const SizedBox(height: 14),
                    DateField(
                      label: 'Date',
                      value: _date,
                      lastDate: DateTime.now(),
                      onChanged: (d) => setState(() => _date = d),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _liters,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Liters', suffixText: 'L'),
                            validator: (v) => positiveNumber(v, 'Liters'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _price,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Price / liter'),
                            validator: (v) => positiveNumber(v, 'Price'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(kRadius),
                      ),
                      child: Row(
                        children: [
                          const Text('Total cost', style: TextStyle(color: AppColors.textSecondary)),
                          const Spacer(),
                          Text(total == null ? '—' : money(total),
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _odometer,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Odometer',
                        suffixText: 'km',
                        helperText: vehicle == null ? null : 'Current reading: ${km(vehicle.odometer)}',
                      ),
                      validator: (v) => positiveNumber(v, 'Odometer'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _station,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Station', prefixIcon: Icon(Icons.place_outlined)),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(onPressed: _busy ? null : _save, child: const Text('Save refueling')),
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
