import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/list_ui.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../../estate/data/estate_models.dart' show formatMoment;
import '../data/admin_api.dart';
import '../data/admin_models.dart';
import 'user_detail_sheet.dart';

/// One estate, school or event organiser: its details, the admin who
/// registered it, its numbers and members, and activating, suspending or
/// rejecting it. Returns true when its status changed.
class OrganizationDetailScreen extends StatefulWidget {
  final int organizationId;

  const OrganizationDetailScreen({super.key, required this.organizationId});

  @override
  State<OrganizationDetailScreen> createState() => _OrganizationDetailScreenState();
}

class _OrganizationDetailScreenState extends State<OrganizationDetailScreen> {
  OrganizationDetails? _details;
  Object? _error;
  bool _busy = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final details = await AdminApi.instance.organization(widget.organizationId);
      if (mounted) {
        setState(() {
          _details = details;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _activateWithPlan() async {
    final organization = _details!.organization;
    final choice = await _showActivationPlanSheet(organization);
    if (choice == null) return;
    setState(() => _busy = true);
    try {
      await AdminApi.instance.setOrganizationStatus(
        organization.id,
        'active',
        expiresAt: choice.expiresAt,
        durationValue: choice.durationValue,
        durationUnit: choice.durationUnit?.key,
      );
      if (!mounted) return;
      _changed = true;
      final expiryNote = choice.expiresAt == null ? '' : ' (expires ${formatMoment(choice.expiresAt!)})';
      showSuccessSnack(context, '${organization.name} is now active$expiryNote.');
      await _load();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<({DateTime? expiresAt, int? durationValue, PlanDurationUnit? durationUnit})?> _showActivationPlanSheet(
    PlatformOrganization organization,
  ) {
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController(text: '30');
    var hasExpiration = true;
    var unit = PlanDurationUnit.days;

    return showModalBottomSheet<({DateTime? expiresAt, int? durationValue, PlanDurationUnit? durationUnit})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final parsedAmount = int.tryParse(amountController.text.trim());
          final previewExpiry = (hasExpiration && parsedAmount != null && parsedAmount > 0)
              ? unit.addTo(DateTime.now(), parsedAmount)
              : null;

          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  organization.status == 'active'
                                      ? 'Update Plan Expiration'
                                      : 'Activate ${organization.name}',
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${organization.admin.fullName} will be notified and can sign in immediately.',
                                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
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
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: AppColors.brandRed,
                        title: const Text('Set plan expiration', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(
                          hasExpiration ? 'Enter duration and choose unit below' : 'No expiration date (active until suspended)',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        value: hasExpiration,
                        onChanged: (value) => setSheetState(() => hasExpiration = value),
                      ),
                      if (hasExpiration) ...[
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: amountController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                decoration: const InputDecoration(
                                  labelText: 'Duration',
                                  hintText: 'e.g. 7',
                                ),
                                onChanged: (_) => setSheetState(() {}),
                                validator: (value) {
                                  final n = int.tryParse((value ?? '').trim());
                                  if (n == null || n < 1) return 'Enter 1 or more';
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 3,
                              child: DropdownButtonFormField<PlanDurationUnit>(
                                initialValue: unit,
                                dropdownColor: AppColors.surface,
                                decoration: const InputDecoration(labelText: 'Unit'),
                                items: PlanDurationUnit.values
                                    .map((u) => DropdownMenuItem(value: u, child: Text(u.label)))
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) setSheetState(() => unit = value);
                                },
                              ),
                            ),
                          ],
                        ),
                        if (previewExpiry != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.event_available_rounded, size: 18, color: AppColors.success),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Expires on ${formatMoment(previewExpiry)}',
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 20),
                      AppButton(
                        text: organization.status == 'active'
                            ? 'Save Plan'
                            : organization.status == 'pending'
                                ? 'Activate'
                                : 'Reactivate',
                        icon: Icons.verified_rounded,
                        onPressed: () {
                          if (hasExpiration && !formKey.currentState!.validate()) return;
                          if (!hasExpiration) {
                            Navigator.pop(context, (expiresAt: null, durationValue: null, durationUnit: null));
                            return;
                          }
                          final amount = int.parse(amountController.text.trim());
                          final expiresAt = unit.addTo(DateTime.now(), amount);
                          Navigator.pop(context, (expiresAt: expiresAt, durationValue: amount, durationUnit: unit));
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _setStatus(String status) async {
    if (status == 'active') {
      await _activateWithPlan();
      return;
    }
    final organization = _details!.organization;
    final (title, message, label) = switch (status) {
      'suspended' => (
          'Suspend ${organization.name}?',
          'Everyone in it is signed out and cannot use it until you reactivate it.',
          'Suspend',
        ),
      _ => (
          'Reject ${organization.name}?',
          'The registration is refused and ${organization.admin.fullName} is told.',
          'Reject',
        ),
    };
    final sure = await confirmAction(context, title: title, message: message, confirmLabel: label, destructive: true);
    if (!sure) return;
    setState(() => _busy = true);
    try {
      await AdminApi.instance.setOrganizationStatus(organization.id, status);
      if (!mounted) return;
      _changed = true;
      showSuccessSnack(context, '${organization.name} is now $status.');
      await _load();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final details = _details;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(details?.organization.name ?? 'Organisation')),
        body: details == null
            ? Center(
                child: _error == null
                    ? const CircularProgressIndicator(color: AppColors.brandRed)
                    : Padding(padding: const EdgeInsets.all(20), child: EmptyState.error(_error!, onRetry: _load)),
              )
            : RefreshIndicator(color: AppColors.brandRed, onRefresh: _load, child: _buildBody(details)),
      ),
    );
  }

  Widget _buildBody(OrganizationDetails details) {
    final organization = details.organization;
    final admin = organization.admin;
    final counts = details.counts;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: AppColors.brandRed.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
              child: Icon(organization.type.icon, color: AppColors.brandRed, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(organization.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    '${organization.type.title} • registered ${formatMoment(organization.createdAt)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            StatusBadge.custom(text: capitalize(organization.status), color: statusColor(organization.status)),
          ],
        ),
        const SizedBox(height: 20),
        _card([
          if (organization.place != null) _row(Icons.place_outlined, 'Location', organization.place!),
          if (organization.expiresAt != null) _row(Icons.event_available_rounded, 'Plan expires', formatMoment(organization.expiresAt!)),
          if (organization.totalHouses != null) _row(Icons.home_work_outlined, 'Houses (declared)', '${organization.totalHouses}'),
          if (organization.schoolType != null) _row(Icons.category_outlined, 'School type', capitalize(organization.schoolType!)),
          if (organization.description != null) _row(Icons.notes_rounded, 'Description', organization.description!),
        ]),
        const SizedBox(height: 16),
        const SectionLabel('REGISTERED BY'),
        _card([
          _row(Icons.person_outline_rounded, 'Name', admin.fullName),
          _row(Icons.alternate_email_rounded, 'Email', admin.email),
          if (admin.phone != null) _row(Icons.phone_android_rounded, 'Phone', admin.phone!),
        ]),
        const SizedBox(height: 16),
        const SectionLabel('NUMBERS'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _count('Members', counts['members']),
            if (organization.type.name == 'estate') ...[
              _count('Streets', counts['streets']),
              _count('Houses', counts['houses']),
              _count('Visitor codes', counts['visitorCodes']),
            ],
            if (organization.type.name == 'school') _count('Classes', counts['classes']),
          ],
        ),
        const SizedBox(height: 20),
        if (_busy)
          const Center(child: CircularProgressIndicator(color: AppColors.brandRed))
        else ...[
          if (organization.status != 'active')
            AppButton(
              text: organization.status == 'pending' ? 'Activate' : 'Reactivate',
              icon: Icons.verified_rounded,
              onPressed: () => _setStatus('active'),
            ),
          if (organization.status == 'active') ...[
            AppButton(
              text: 'Update Plan Expiration',
              icon: Icons.event_repeat_rounded,
              onPressed: _activateWithPlan,
            ),
            const SizedBox(height: 10),
            AppButton(text: 'Suspend', icon: Icons.pause_circle_outline_rounded, isSecondary: true, onPressed: () => _setStatus('suspended')),
          ],
          if (organization.status == 'pending') ...[
            const SizedBox(height: 10),
            AppButton(text: 'Reject', icon: Icons.block_rounded, isSecondary: true, onPressed: () => _setStatus('rejected')),
          ],
        ],
        const SizedBox(height: 24),
        SectionLabel('MEMBERS (${details.members.length})'),
        if (details.members.isEmpty)
          const EmptyState(icon: Icons.people_outline_rounded, title: 'No members yet')
        else
          for (final member in details.members)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => showUserDetailSheet(context, member.userId),
                title: Text(member.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text('${member.roleLabel} • ${member.email}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                trailing: StatusBadge.custom(text: capitalize(member.status), color: statusColor(member.status)),
              ),
            ),
      ],
    );
  }

  Widget _card(List<Widget> rows) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: rows),
    );
  }

  Widget _row(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            SizedBox(width: 110, child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary))),
            Expanded(child: Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
          ],
        ),
      );

  Widget _count(String label, int? value) => Container(
        width: 100,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${value ?? 0}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
          ],
        ),
      );
}
