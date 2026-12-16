import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/refresh.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/common_widgets.dart';
import '../profile/change_password_screen.dart';
import '../profile/edit_profile_screen.dart';
import '../subscription_screen.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      title: 'Log out?',
      message: 'You will need to log in again with your phone number.',
      confirmLabel: 'Log out',
    );
    if (!ok || !context.mounted) return;
    final auth = context.read<AuthProvider>();
    clearAll(context);
    await auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final settings = context.watch<SettingsProvider>();
    if (user == null) return const SizedBox.shrink();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: AppColors.primary,
                      child: Text(initialsOf(user.name),
                          style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(height: 12),
                    Text(user.name, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    if (user.email.isNotEmpty) _Detail(Icons.mail_outline, user.email),
                    _Detail(Icons.phone_outlined, user.phone.isEmpty ? 'No phone number' : user.phone),
                    _Detail(Icons.calendar_today_outlined, 'Member since ${dateLabel(user.createdAt)}'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SectionHeader('Account'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _NavTile(Icons.edit_outlined, 'Edit profile', () => push(context, const EditProfileScreen())),
                    const Divider(height: 1, indent: 56),
                    _NavTile(Icons.lock_reset_outlined, 'Change password', () => push(context, const ChangePasswordScreen())),
                    const Divider(height: 1, indent: 56),
                    _NavTile(Icons.workspace_premium_outlined, 'Subscription Status', () => push(context, const SubscriptionScreen())),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SectionHeader('Security & alerts'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.fingerprint),
                      title: const Text('Biometric lock'),
                      subtitle: const Text('Require fingerprint / face to open the app'),
                      value: settings.biometricEnabled,
                      onChanged: (v) async {
                        final err = await settings.setBiometric(v);
                        if (context.mounted) {
                          showSnack(context, err ?? 'Biometric lock ${v ? 'enabled' : 'disabled'}', error: err != null);
                        }
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    SwitchListTile(
                      secondary: const Icon(Icons.notifications_active_outlined),
                      title: const Text('Notifications'),
                      subtitle: const Text('Reminders and vehicle alerts on this device'),
                      value: settings.notificationsEnabled,
                      onChanged: (v) async {
                        final err = await settings.setNotifications(v);
                        if (!context.mounted) return;
                        if (v && err == null) await refreshAll(context); // reschedules reminders
                        if (context.mounted) {
                          showSnack(context, err ?? 'Notifications ${v ? 'enabled' : 'disabled'}', error: err != null);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text('Vehicle Tracker 1.0.0 · Offline edition',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Detail extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Detail(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            Flexible(child: Text(text, style: const TextStyle(color: AppColors.textSecondary))),
          ],
        ),
      );
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _NavTile(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: AppColors.text),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        onTap: onTap,
      );
}
