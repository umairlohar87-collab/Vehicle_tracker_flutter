import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/expense.dart';
import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/vehicle_selector.dart';

class AddExpenseScreen extends StatefulWidget {
  final String? vehicleId;
  const AddExpenseScreen({super.key, this.vehicleId});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  String _category = 'service';
  String? _vehicleId;
  String? _receiptPath;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final editable = context.read<VehicleProvider>().vehicles.where((v) => v.canEdit).toList();
    _vehicleId = widget.vehicleId ?? (editable.length == 1 ? editable.first.id : null);
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickReceipt() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take photo'),
              onTap: () => Navigator.pop(c, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(c, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final picked = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 80);
      if (picked == null) return;
      // Copy into app storage so the receipt survives cache clearing.
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(docs.path, 'receipts'));
      await dir.create(recursive: true);
      final ext = p.extension(picked.path).isEmpty ? '.jpg' : p.extension(picked.path);
      final dest = p.join(dir.path, '${const Uuid().v4()}$ext');
      await File(picked.path).copy(dest);
      setState(() => _receiptPath = dest);
    } catch (e) {
      if (mounted) showSnack(context, 'Could not attach receipt: $e', error: true);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final user = context.read<AuthProvider>().user!;
    final now = DateTime.now();
    try {
      await context.read<ExpenseProvider>().add(Expense(
            vehicleId: _vehicleId!,
            userId: user.id,
            date: DateTime(_date.year, _date.month, _date.day, now.hour, now.minute),
            category: _category,
            amount: double.parse(_amount.text.trim()),
            note: _note.text.trim(),
            receiptPath: _receiptPath,
          ));
      if (!mounted) return;
      showSnack(context, 'Expense saved');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, apiErrorMessage(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Expense')),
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
                    VehicleSelector(value: _vehicleId, editableOnly: true, onChanged: (v) => setState(() => _vehicleId = v)),
                    const SizedBox(height: 14),
                    DateField(label: 'Date', value: _date, lastDate: DateTime.now(), onChanged: (d) => setState(() => _date = d)),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        for (final c in kExpenseCategories)
                          DropdownMenuItem(
                            value: c,
                            child: Row(children: [
                              Icon(kExpenseIcons[c], size: 18, color: AppColors.textSecondary),
                              const SizedBox(width: 10),
                              Text(capitalize(c)),
                            ]),
                          ),
                      ],
                      onChanged: (v) => setState(() => _category = v ?? _category),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _amount,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Amount', prefixText: '$kCurrency '),
                      validator: (v) => positiveNumber(v, 'Amount'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _note,
                      maxLines: 3,
                      minLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Note', alignLabelWithHint: true),
                    ),
                    const SizedBox(height: 14),
                    if (_receiptPath == null)
                      OutlinedButton.icon(
                        onPressed: _pickReceipt,
                        icon: const Icon(Icons.receipt_outlined),
                        label: const Text('Attach receipt (optional)'),
                      )
                    else
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(kRadius),
                            child: Image.file(File(_receiptPath!), height: 180, width: double.infinity, fit: BoxFit.cover),
                          ),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: IconButton.filled(
                              style: IconButton.styleFrom(backgroundColor: Colors.black54),
                              icon: const Icon(Icons.close, color: Colors.white),
                              onPressed: () => setState(() => _receiptPath = null),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 22),
                    FilledButton(onPressed: _busy ? null : _save, child: const Text('Save expense')),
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
