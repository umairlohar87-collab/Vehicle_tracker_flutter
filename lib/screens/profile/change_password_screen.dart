import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/common_widgets.dart';
import '../auth/auth_scaffold.dart' show PasswordField;

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final err = await context.read<AuthProvider>().changePassword(_current.text, _next.text);
    if (!mounted) return;
    if (err != null) {
      setState(() => _busy = false);
      showSnack(context, err, error: true);
      return;
    }
    showSnack(context, 'Password changed');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change password')),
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
                    PasswordField(
                      controller: _current,
                      label: 'Current password',
                      action: TextInputAction.next,
                      validator: (v) => (v ?? '').isEmpty ? 'Enter your current password' : null,
                    ),
                    const SizedBox(height: 14),
                    PasswordField(
                      controller: _next,
                      label: 'New password',
                      action: TextInputAction.next,
                      validator: (v) {
                        if ((v ?? '').length < 6) return 'At least 6 characters';
                        if (v == _current.text) return 'Must differ from current password';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    PasswordField(
                      controller: _confirm,
                      label: 'Confirm new password',
                      onSubmitted: _save,
                      validator: (v) => v != _next.text ? 'Passwords do not match' : null,
                    ),
                    const SizedBox(height: 22),
                    FilledButton(onPressed: _busy ? null : _save, child: const Text('Update password')),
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
