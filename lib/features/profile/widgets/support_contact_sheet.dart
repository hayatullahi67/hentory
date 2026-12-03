import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/enums.dart';
import '../../../core/services/account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';

/// Official Hentory support / Super Admin contact details.
class HentorySupport {
  HentorySupport._();

  static const String email = 'hentoryapp@gmail.com';
  static const String phone = '07065117724';
  static const String whatsAppNumber = '2347065117724';
}

/// Mobile slide-up sheet allowing any user to contact the Hentory app owner
/// (Super Admin) by phone, email, or WhatsApp, or lodge a structured complaint.
Future<void> showSupportContactSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _SupportContactSheet(),
  );
}

class _SupportContactSheet extends StatefulWidget {
  const _SupportContactSheet();

  @override
  State<_SupportContactSheet> createState() => _SupportContactSheetState();
}

class _SupportContactSheetState extends State<_SupportContactSheet> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _copy(String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) showSuccessSnack(context, '$label copied to clipboard.');
  }

  Future<void> _launch(Uri uri, {required String fallbackText, required String fallbackLabel}) async {
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        await _copy(fallbackText, fallbackLabel);
      }
    } catch (_) {
      if (mounted) await _copy(fallbackText, fallbackLabel);
    }
  }

  String _encodeQuery(Map<String, String> params) {
    return params.entries
        .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }

  Future<void> _submitComplaint() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);

    final user = AccountService.instance.user;
    final membership = AccountService.instance.activeMembership;
    final subject = '[Hentory Complaint] ${_subjectController.text.trim()}';
    final body = [
      _messageController.text.trim(),
      '',
      '--- Account Details ---',
      if (user != null) 'Name: ${user.fullName}',
      if (user != null) 'Email: ${user.email}',
      if (user?.phone != null && user!.phone!.isNotEmpty) 'Phone: ${user.phone}',
      if (membership != null) 'Role: ${membership.role.title}',
      if (membership != null) 'Organisation: ${membership.organization.name}',
    ].join('\n');

    final mailUri = Uri(
      scheme: 'mailto',
      path: HentorySupport.email,
      query: _encodeQuery({'subject': subject, 'body': body}),
    );

    try {
      final launched = await launchUrl(mailUri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (launched) {
        Navigator.pop(context);
      } else {
        await Clipboard.setData(ClipboardData(text: 'To: ${HentorySupport.email}\nSubject: $subject\n\n$body'));
        if (mounted) {
          showSuccessSnack(context, 'No email app found. Complaint details copied — send to ${HentorySupport.email}.');
        }
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: 'To: ${HentorySupport.email}\nSubject: $subject\n\n$body'));
      if (mounted) {
        showSuccessSnack(context, 'Complaint details copied — send to ${HentorySupport.email}.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Help & Support', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          SizedBox(height: 4),
                          Text(
                            'Reach Hentory Support to lodge a complaint or request assistance.',
                            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _ContactTile(
                  icon: Icons.email_outlined,
                  title: 'Email Support',
                  value: HentorySupport.email,
                  onTap: () => _launch(
                    Uri(scheme: 'mailto', path: HentorySupport.email),
                    fallbackText: HentorySupport.email,
                    fallbackLabel: 'Support email',
                  ),
                  onCopy: () => _copy(HentorySupport.email, 'Support email'),
                ),
                const SizedBox(height: 10),
                _ContactTile(
                  icon: Icons.phone_outlined,
                  title: 'Call Support',
                  value: HentorySupport.phone,
                  onTap: () => _launch(
                    Uri(scheme: 'tel', path: HentorySupport.phone),
                    fallbackText: HentorySupport.phone,
                    fallbackLabel: 'Support phone number',
                  ),
                  onCopy: () => _copy(HentorySupport.phone, 'Support phone number'),
                ),
                const SizedBox(height: 10),
                _ContactTile(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'WhatsApp Support',
                  value: HentorySupport.phone,
                  onTap: () => _launch(
                    Uri.parse('https://wa.me/${HentorySupport.whatsAppNumber}'),
                    fallbackText: HentorySupport.phone,
                    fallbackLabel: 'WhatsApp number',
                  ),
                  onCopy: () => _copy(HentorySupport.phone, 'WhatsApp number'),
                ),
                const SizedBox(height: 22),
                const Text(
                  'LODGE A COMPLAINT',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _subjectController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    hintText: 'e.g. Account activation, Billing, App issue',
                    prefixIcon: Icon(Icons.subject_rounded, size: 20),
                  ),
                  validator: (v) => (v ?? '').trim().length < 3 ? 'Enter a brief subject' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _messageController,
                  minLines: 3,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Complaint / Message',
                    hintText: 'Describe the issue so our team can resolve it quickly...',
                    alignLabelWithHint: true,
                  ),
                  validator: (v) => (v ?? '').trim().length < 8 ? 'Please describe your complaint' : null,
                ),
                const SizedBox(height: 18),
                AppButton(
                  text: 'Send Complaint',
                  icon: Icons.send_rounded,
                  isLoading: _sending,
                  onPressed: _submitComplaint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;
  final VoidCallback onCopy;

  const _ContactTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: AppColors.brandRed.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(icon, color: AppColors.brandRed, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        subtitle: Text(value, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
        trailing: IconButton(
          tooltip: 'Copy',
          icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.textSecondary),
          onPressed: onCopy,
        ),
      ),
    );
  }
}
