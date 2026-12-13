import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/subscription.dart';
import '../providers/auth_provider.dart';
import '../repositories/subscription_repo.dart';
import '../widgets/common_widgets.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  late final Future<Subscription> _future =
      SubscriptionRepo().forUser(context.read<AuthProvider>().user!.id);

  void _showUpgrade() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.workspace_premium, color: AppColors.warning, size: 48),
              const SizedBox(height: 12),
              Text('Upgrade to Premium', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text('Payment integration coming soon.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: 15)),
              const SizedBox(height: 20),
              FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK')),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subscription Status')),
      body: FutureBuilder<Subscription>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final s = snap.data!;
          final premium = s.isPremium;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              PageBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      color: premium ? AppColors.warning : AppColors.primary,
                      child: Row(
                        children: [
                          Icon(premium ? Icons.workspace_premium : Icons.star_border, color: Colors.white, size: 40),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Current plan', style: TextStyle(color: Colors.white70)),
                                Text(premium ? 'Premium' : 'Free',
                                    style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                              ],
                            ),
                          ),
                          Badge2(s.status.toUpperCase(), color: Colors.white),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    AppCard(
                      child: Column(children: [
                        InfoRow('Started', dateLabel(s.startedAt)),
                        InfoRow('Renews / expires', s.expiresAt == null ? 'Never' : dateLabel(s.expiresAt!)),
                      ]),
                    ),
                    const SectionHeader('Plan features'),
                    AppCard(
                      child: Column(children: [
                        _Feature('Unlimited vehicles', true),
                        _Feature('Fuel & expense logs', true),
                        _Feature('Reminders & local notifications', true),
                        _Feature('Monthly CSV reports', true),
                        _Feature('PDF report export', premium),
                        _Feature('Advanced fuel analytics', premium),
                        _Feature('Priority support', premium),
                      ]),
                    ),
                    const SizedBox(height: 20),
                    if (!premium)
                      FilledButton.icon(
                        onPressed: _showUpgrade,
                        icon: const Icon(Icons.workspace_premium),
                        label: const Text('Upgrade to Premium'),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  final String label;
  final bool included;
  const _Feature(this.label, this.included);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(included ? Icons.check_circle : Icons.lock_outline,
              size: 20, color: included ? AppColors.success : AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label, style: TextStyle(color: included ? AppColors.text : AppColors.textSecondary)),
          ),
          if (!included) const Badge2('Premium', color: AppColors.warning),
        ]),
      );
}
