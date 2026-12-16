import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import 'gate_scaffold.dart';

/// Hard backend gate: shown whenever the backend cannot be reached. No other
/// screen is reachable from here and nothing is served from a cache.
class ServiceUnavailableScreen extends StatefulWidget {
  const ServiceUnavailableScreen({super.key});

  @override
  State<ServiceUnavailableScreen> createState() => _ServiceUnavailableScreenState();
}

class _ServiceUnavailableScreenState extends State<ServiceUnavailableScreen> {
  bool _busy = false;

  Future<void> _retry() async {
    setState(() => _busy = true);
    await context.read<AuthProvider>().retry();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: GateScaffold(
        icon: Icons.cloud_off_rounded,
        color: AppColors.danger,
        title: 'Service unavailable',
        message: 'Service unavailable — start backend and retry.\nCheck your internet connection.',
        actions: [
          FilledButton.icon(
            onPressed: _busy ? null : _retry,
            icon: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                : const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
