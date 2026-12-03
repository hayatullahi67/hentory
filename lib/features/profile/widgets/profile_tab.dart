import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import 'profile_summary_card.dart';
import 'support_contact_sheet.dart';

/// The "Profile" tab of a dashboard: the real profile card, switching
/// accounts, any extra links the dashboard adds, and signing out.
class ProfileTab extends StatelessWidget {
  final List<Widget> extra;

  const ProfileTab({super.key, this.extra = const []});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const ProfileSummaryCard(),
        const SizedBox(height: 16),
        _LinkCard(
          icon: Icons.switch_account_rounded,
          title: 'Your Accounts',
          subtitle: 'Switch to another estate, school or event you belong to',
          onTap: () => AccountSwitcherSheet.show(context),
        ),
        for (final widget in extra) ...[const SizedBox(height: 10), widget],
        const SizedBox(height: 10),
        _LinkCard(
          icon: Icons.support_agent_rounded,
          title: 'Help & Support',
          subtitle: 'Lodge a complaint or contact Hentory Admin',
          onTap: () => showSupportContactSheet(context),
        ),
        const SizedBox(height: 24),
        AppButton(
          text: 'Sign Out',
          isSecondary: true,
          icon: Icons.logout_rounded,
          onPressed: () => signOut(context),
        ),
      ],
    );
  }
}

/// A tappable row card used on profile tabs.
class ProfileLinkCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const ProfileLinkCard({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) => _LinkCard(icon: icon, title: title, subtitle: subtitle, onTap: onTap);
}

class _LinkCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _LinkCard({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: AppColors.brandRed.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(icon, color: AppColors.brandRed, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
