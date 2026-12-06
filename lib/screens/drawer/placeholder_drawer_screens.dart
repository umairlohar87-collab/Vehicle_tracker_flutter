import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/fleet_models.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

class AddRefuelingScreen extends StatelessWidget {
  const AddRefuelingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO: endpoint missing — no refueling endpoints exist in vechicle_tracker/vehicle-tracker/app/api/.
    return const MissingEndpointPlaceholder(
      title: 'Add Refueling',
      icon: Icons.local_gas_station_outlined,
      expectedFeature: 'Log a refueling entry for a vehicle.',
      note: 'No refueling API endpoint exists in the existing backend.',
    );
  }
}

class RefuelingLogScreen extends StatelessWidget {
  const RefuelingLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO: endpoint missing — no refueling log endpoint exists in backend.
    return const MissingEndpointPlaceholder(
      title: 'Refueling Log',
      icon: Icons.receipt_long_outlined,
      expectedFeature: 'View chronological refueling entries.',
      note: 'No refueling API endpoint exists in the existing backend.',
    );
  }
}

class RefuelingSummaryScreen extends StatelessWidget {
  const RefuelingSummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO: endpoint missing — no refueling summary endpoint exists in backend.
    return const MissingEndpointPlaceholder(
      title: 'Refueling Summary',
      icon: Icons.summarize_outlined,
      expectedFeature: 'Fuel volume, cost, and efficiency totals.',
      note: 'No refueling API endpoint exists in the existing backend.',
    );
  }
}

class AddExpenseScreen extends StatelessWidget {
  const AddExpenseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO: endpoint missing — no standalone expense endpoint exists in backend.
    return const MissingEndpointPlaceholder(
      title: 'Add Expense',
      icon: Icons.add_card_outlined,
      expectedFeature: 'Record a fleet expense.',
      note: 'No expense API endpoint exists in the existing backend.',
    );
  }
}

class ExpenseLogScreen extends StatelessWidget {
  const ExpenseLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO: endpoint missing — no expense log endpoint exists in backend.
    return const MissingEndpointPlaceholder(
      title: 'Expense Log',
      icon: Icons.list_alt_outlined,
      expectedFeature: 'Browse recorded expenses.',
      note: 'No expense API endpoint exists in the existing backend.',
    );
  }
}

class ExpenseSummaryScreen extends StatelessWidget {
  const ExpenseSummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO: endpoint missing — no expense summary endpoint exists in backend.
    return const MissingEndpointPlaceholder(
      title: 'Expense Summary',
      icon: Icons.pie_chart_outline,
      expectedFeature: 'Expense breakdown by category and vehicle.',
      note: 'No expense API endpoint exists in the existing backend.',
    );
  }
}

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  OrganizationInfo? _org;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final json = await context.read<ApiClient>().get('/api/v1/organization');
      if (json['organization'] is Map<String, dynamic> && mounted) {
        setState(() {
          _org = OrganizationInfo.fromJson(
            json['organization'] as Map<String, dynamic>,
          );
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subscription')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_org != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.business_outlined),
                title: Text(_org!.name),
                subtitle: Text(
                  '${_org!.vehiclesCount} vehicles · ${_org!.devicesCount} trackers · ${_org!.usersCount} users',
                ),
              ),
            ),
          const SizedBox(height: 12),
          // TODO: endpoint missing — no billing/subscription endpoint exists in backend.
          const Card(
            child: ListTile(
              leading: Icon(Icons.workspace_premium_outlined),
              title: Text('Subscription Status'),
              subtitle: Text(
                'TODO: endpoint missing — no subscription/billing API route exists in the backend.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
