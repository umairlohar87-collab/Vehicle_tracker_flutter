import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import 'gate_scaffold.dart';

class RejectedScreen extends StatelessWidget {
  const RejectedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: GateScaffold(
        icon: Icons.block_rounded,
        color: AppColors.danger,
        title: 'Your account was rejected.',
        message: 'An administrator rejected this account. Contact support if you think this is a mistake.',
        actions: [
          OutlinedButton(
            onPressed: () => context.read<AuthProvider>().backToLogin(),
            child: const Text('Back to login'),
          ),
        ],
      ),
    );
  }
}
