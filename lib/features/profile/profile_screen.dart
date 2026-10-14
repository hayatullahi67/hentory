import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/enums.dart';
import '../../core/models/account_models.dart';
import '../../core/services/account_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/account_switcher_sheet.dart';
import '../auth/auth_flow.dart';
import '../notifications/notifications_screen.dart';
import 'change_email_screen.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import 'widgets/user_avatar.dart';

/// The signed-in user's profile: photo, details, the account in use, and
/// everything they can change about themselves.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AccountService _accounts = AccountService.instance;
  bool _photoBusy = false;

  Future<void> _refresh() async {
    try {
      await _accounts.refreshProfile();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<void> _changePhoto() async {
    final hasPhoto = _accounts.user?.photoUrl != null;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded, color: AppColors.brandRed),
              title: const Text('Take a photo', style: TextStyle(color: AppColors.textPrimary)),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.brandRed),
              title: const Text('Choose from gallery', style: TextStyle(color: AppColors.textPrimary)),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                title: const Text('Remove photo', style: TextStyle(color: AppColors.error)),
                onTap: () => Navigator.pop(context, 'remove'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    setState(() => _photoBusy = true);
    try {
      if (choice == 'remove') {
        await _accounts.removePhoto();
        if (mounted) showSuccessSnack(context, 'Photo removed.');
      } else {
        final picked = await ImagePicker().pickImage(
          source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 85,
        );
        if (picked == null) return;
        await _accounts.uploadPhoto(await picked.readAsBytes(), picked.name);
        if (mounted) showSuccessSnack(context, 'Photo updated.');
      }
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  void _open(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _accounts,
      builder: (context, _) {
        final user = _accounts.user;
        if (user == null) return const Scaffold(body: SizedBox.shrink());
        final active = _accounts.activeMembership;
        return Scaffold(
          appBar: AppBar(title: const Text('My Profile')),
          body: RefreshIndicator(
            color: AppColors.brandRed,
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: Stack(
                    children: [
                      UserAvatar(user: user, radius: 48),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Material(
                          color: AppColors.brandRed,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _photoBusy ? null : _changePhoto,
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: _photoBusy
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.photo_camera_rounded, size: 16, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  user.fullName,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                _section('PERSONAL DETAILS', [
                  _row(Icons.person_outline_rounded, 'Full name', user.fullName),
                  _row(Icons.alternate_email_rounded, 'Email', user.email, badge: user.emailVerified ? 'Confirmed' : null),
                  _row(Icons.phone_android_rounded, 'Phone', user.phone ?? 'Not added'),
                ]),
                const SizedBox(height: 20),

                if (active != null) ...[
                  _section('ACCOUNT IN USE', [
                    _row(Icons.domain_rounded, active.organization.type.title, active.organization.name),
                    _row(active.role.icon, 'Role', active.roleLabel),
                    if (active.detail != null) _row(Icons.place_outlined, _detailLabel(active), active.detail!),
                    if (active.pendingChange != null)
                      _row(Icons.hourglass_top_rounded, 'Move requested', '${active.pendingChange!} (waiting for approval)'),
                  ]),
                  const SizedBox(height: 20),
                ],

                _section('SETTINGS', [
                  _action(Icons.edit_rounded, 'Edit profile', () => _open(const EditProfileScreen())),
                  _action(Icons.lock_reset_rounded, 'Change password', () => _open(const ChangePasswordScreen())),
                  _action(Icons.mail_outline_rounded, 'Change email address', () => _open(const ChangeEmailScreen())),
                  _action(Icons.notifications_outlined, 'Notifications', () => _open(const NotificationsScreen())),
                  _action(Icons.switch_account_rounded, 'Switch account', () => AccountSwitcherSheet.show(context)),
                ]),
                const SizedBox(height: 20),

                _section('SIGN OUT', [
                  _action(Icons.logout_rounded, 'Sign out', () => signOut(context), color: AppColors.error),
                  _action(Icons.devices_rounded, 'Sign out of all devices', () => signOut(context, everywhere: true)),
                ]),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _detailLabel(Membership membership) => switch (membership.role.name) {
        'resident' => 'House',
        'teacher' => 'Class',
        'eventSecurity' => 'Event',
        _ => 'Details',
      };

  Widget _section(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.8),
        ),
        const SizedBox(height: 8),
        // A Material (not a coloured box) so the rows' tap ripple shows.
        Material(
          color: AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(color: AppColors.border, height: 1),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(IconData icon, String label, String value, {String? badge}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              ],
            ),
          ),
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(badge, style: const TextStyle(color: AppColors.success, fontSize: 10.5, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }

  Widget _action(IconData icon, String label, VoidCallback onTap, {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? AppColors.textSecondary),
      title: Text(label, style: TextStyle(color: color ?? AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
      trailing: Icon(Icons.chevron_right_rounded, color: color ?? AppColors.textSecondary),
      onTap: onTap,
    );
  }
}
