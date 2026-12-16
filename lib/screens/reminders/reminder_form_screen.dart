import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../models/reminder.dart';
import '../../providers/auth_provider.dart';
import '../../providers/reminder_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/vehicle_selector.dart';

enum _DueBy { date, odometer }

class ReminderFormScreen extends StatefulWidget {
  final String? vehicleId;
  const ReminderFormScreen({super.key, this.vehicleId});

  @override
  State<ReminderFormScreen> createState() => _ReminderFormScreenState();
}

class _ReminderFormScreenState extends State<ReminderFormScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _odometer = TextEditingController();
  String _type = kReminderTypes.first;
  _DueBy _dueBy = _DueBy.date;
  DateTime? _date;
  String? _vehicleId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final editable = context.read<VehicleProvider>().vehicles.where((v) => v.canEdit).toList();
    _vehicleId = widget.vehicleId ?? (editable.length == 1 ? editable.first.id : null);
  }

  @override
  void dispose() {
    _title.dispose();
    _odometer.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final user = context.read<AuthProvider>().user!;
    try {
      await context.read<ReminderProvider>().add(Reminder(
            vehicleId: _vehicleId!,
            userId: user.id,
            title: _title.text.trim(),
            type: _type,
            dueDate: _dueBy == _DueBy.date ? _date : null,
            dueOdometer: _dueBy == _DueBy.odometer ? double.parse(_odometer.text.trim()) : null,
            createdAt: DateTime.now(),
          ));
      if (!mounted) return;
      showSnack(context, _dueBy == _DueBy.date ? 'Reminder saved — you’ll be notified a day before' : 'Reminder saved');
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
    return Scaffold(
      appBar: AppBar(title: const Text('Add Reminder')),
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
                    TextFormField(
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Title', hintText: 'e.g. Engine oil change'),
                      validator: (v) => requiredText(v, 'Title'),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _type,
                      decoration: const InputDecoration(labelText: 'Type'),
                      items: [for (final t in kReminderTypes) DropdownMenuItem(value: t, child: Text(t))],
                      onChanged: (v) => setState(() => _type = v ?? _type),
                    ),
                    const SizedBox(height: 14),
                    VehicleSelector(value: _vehicleId, editableOnly: true, onChanged: (v) => setState(() => _vehicleId = v)),
                    const SizedBox(height: 16),
                    SegmentedButton<_DueBy>(
                      segments: const [
                        ButtonSegment(value: _DueBy.date, icon: Icon(Icons.event_outlined), label: Text('Due date')),
                        ButtonSegment(value: _DueBy.odometer, icon: Icon(Icons.speed), label: Text('Odometer')),
                      ],
                      selected: {_dueBy},
                      onSelectionChanged: (s) => setState(() => _dueBy = s.first),
                    ),
                    const SizedBox(height: 14),
                    if (_dueBy == _DueBy.date)
                      DateField(
                        label: 'Due date',
                        value: _date,
                        firstDate: DateTime.now().subtract(const Duration(days: 365)),
                        onChanged: (d) => setState(() => _date = d),
                      )
                    else
                      TextFormField(
                        controller: _odometer,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Due at odometer',
                          suffixText: 'km',
                          helperText: vehicle == null ? null : 'Current reading: ${km(vehicle.odometer)}',
                        ),
                        validator: (v) => positiveNumber(v, 'Odometer'),
                      ),
                    const SizedBox(height: 22),
                    FilledButton(onPressed: _busy ? null : _save, child: const Text('Save reminder')),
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
