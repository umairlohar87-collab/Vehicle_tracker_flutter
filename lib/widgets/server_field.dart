import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

/// Collapsible server URL editor matching `VehicleTrackerApp/src/components/server-field.tsx`.
/// Allows pointing the app at a LAN IP or deployed backend without rebuilding.
class ServerField extends StatefulWidget {
  const ServerField({super.key});

  @override
  State<ServerField> createState() => _ServerFieldState();
}

class _ServerFieldState extends State<ServerField> {
  bool _open = false;
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: context.read<AuthProvider>().serverUrl,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!_open) {
      return TextButton(
        onPressed: () {
          _controller.text = auth.serverUrl;
          setState(() => _open = true);
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.dns_outlined, size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '${auth.serverUrl}  ·  Change',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _controller,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Server address',
                hintText: 'https://tracker.example.com',
                helperText: 'Where the Vehicle Tracker backend runs.',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => setState(() => _open = false),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () async {
                    await auth.setServerUrl(_controller.text);
                    if (mounted) setState(() => _open = false);
                  },
                  child: const Text('Use this server'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
