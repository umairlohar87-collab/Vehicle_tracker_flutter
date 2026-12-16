import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common_widgets.dart';
import 'gate_scaffold.dart';

class PendingApprovalScreen extends StatefulWidget {
  const PendingApprovalScreen({super.key});

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  bool _busy = false;

  Future<void> _refresh() async {
    setState(() => _busy = true);
    final msg = await context.read<AuthProvider>().refreshApproval();
    if (!mounted) return;
    setState(() => _busy = false);
    if (msg != null) showSnack(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    final phone = context.watch<AuthProvider>().pendingPhone;
    return PopScope(
      canPop: false,
      child: GateScaffold(
        icon: Icons.hourglass_top_rounded,
        color: AppColors.warning,
        title: 'Waiting for admin approval',
        message: 'Your account${phone == null ? '' : ' ($phone)'} has been created. '
            'An admin needs to approve it before you can use the app.',
        actions: [
          FilledButton.icon(
            onPressed: _busy ? null : _refresh,
            icon: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                : const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => context.read<AuthProvider>().backToLogin(),
            child: const Text('Back to login'),
          ),
        ],
      ),
    );
  }
}
