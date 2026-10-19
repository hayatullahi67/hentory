import 'package:flutter/material.dart';
import '../../../core/services/account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../data/estate_api.dart';
import '../data/estate_models.dart';
import '../widgets/pass_validity_fields.dart';
import '../widgets/visitor_pass_sheet.dart';

/// Create a visitor code: who is coming, why, and the day and hours it works.
///
/// A resident's code is always for their own house. The estate admin
/// ([forAdmin]) chooses the street and house the visitor is going to.
class IssuePassForm extends StatefulWidget {
  final bool forAdmin;

  /// Called after a code is created and shown.
  final VoidCallback? onIssued;

  const IssuePassForm({super.key, this.forAdmin = false, this.onIssued});

  @override
  State<IssuePassForm> createState() => _IssuePassFormState();
}

class _IssuePassFormState extends State<IssuePassForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  PassPurpose _purpose = PassPurpose.personal;
  PassValidity _validity = PassValidity.defaultFor(DateTime.now());
  int _validityKey = 0;
  bool _isSaving = false;

  // Admin only: the house being visited.
  List<EstateStreet>? _streets;
  EstateStreet? _street;
  EstateHouse? _house;

  @override
  void initState() {
    super.initState();
    if (widget.forAdmin) _loadStreets();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadStreets() async {
    try {
      final streets = await EstateApi.instance.streets();
      if (mounted) setState(() => _streets = streets);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<T?> _choose<T>(String title, List<T> options, String Function(T) label) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              const Divider(color: AppColors.border, height: 1),
              Flexible(
                child: options.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(28),
                        child: Text('Nothing here yet. Add streets and houses in Settings first.', textAlign: TextAlign.center),
                      )
                    : ListView(
                        shrinkWrap: true,
                        children: [
                          for (final option in options)
                            ListTile(
                              title: Text(label(option), style: const TextStyle(color: AppColors.textPrimary)),
                              onTap: () => Navigator.pop(context, option),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final problem = _validity.validate(DateTime.now());
    if (problem != null) {
      showErrorSnack(context, problem);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    try {
      final pass = await EstateApi.instance.createPass(
        visitorName: _nameController.text,
        phone: _phoneController.text,
        purpose: _purpose,
        validFrom: _validity.validFrom,
        validTo: _validity.validTo,
        houseId: widget.forAdmin ? _house!.id : null,
      );
      if (!mounted) return;
      _nameController.clear();
      _phoneController.clear();
      setState(() {
        _purpose = PassPurpose.personal;
        _validity = PassValidity.defaultFor(DateTime.now());
        _validityKey++;
      });
      showSuccessSnack(context, 'Code created for ${pass.visitorName}. Share it with them.');
      await showVisitorPassSheet(context, pass, canRevoke: true);
      widget.onIssued?.call();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = AccountService.instance.activeMembership;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.brandRed.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.brandRed.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.qr_code_2_rounded, color: AppColors.brandRed),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.forAdmin
                          ? 'Create a code for a visitor to any house in the estate. It works once, only inside the time you set.'
                          : 'Your visitor will be expected at ${account?.detail ?? 'your house'}. The code works once, only inside the time you set.',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.textPrimary, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (widget.forAdmin) ...[
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      key: ValueKey('street-${_street?.id}'),
                      labelText: 'Street',
                      hintText: _streets == null ? 'Loading...' : 'Select street',
                      controller: TextEditingController(text: _street?.name ?? ''),
                      readOnly: true,
                      suffixIcon: const Icon(Icons.arrow_drop_down_rounded),
                      onTap: _streets == null
                          ? null
                          : () async {
                              final street = await _choose('Select Street', _streets!, (s) => s.name);
                              if (street != null && street.id != _street?.id) {
                                setState(() {
                                  _street = street;
                                  _house = null;
                                });
                              }
                            },
                      validator: (_) => _street == null ? 'Select the street' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      key: ValueKey('house-${_house?.id}'),
                      labelText: 'House',
                      hintText: 'Select house',
                      controller: TextEditingController(text: _house?.number ?? ''),
                      readOnly: true,
                      suffixIcon: const Icon(Icons.arrow_drop_down_rounded),
                      onTap: _street == null
                          ? null
                          : () async {
                              final house = await _choose('Select House on ${_street!.name}', _street!.houses, (h) => h.number);
                              if (house != null) setState(() => _house = house);
                            },
                      validator: (_) => _house == null ? 'Select the house' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            AppTextField(
              labelText: 'Visitor Full Name',
              hintText: 'e.g. Alice Smith',
              controller: _nameController,
              prefixIcon: Icons.person_outline_rounded,
              validator: (v) => (v ?? '').trim().length < 2 ? "Enter the visitor's name" : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'Visitor Phone (optional)',
              hintText: 'e.g. +234 803 123 4567',
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              prefixIcon: Icons.phone_android_rounded,
              validator: (v) {
                final phone = (v ?? '').replaceAll(RegExp(r'[\s\-().]'), '');
                if (phone.isEmpty) return null;
                return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone) ? null : 'Enter a valid phone number';
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<PassPurpose>(
              initialValue: _purpose,
              isExpanded: true,
              dropdownColor: AppColors.surface,
              decoration: const InputDecoration(labelText: 'Purpose of Visit', prefixIcon: Icon(Icons.category_rounded, size: 20)),
              items: PassPurpose.values
                  .map((p) => DropdownMenuItem(value: p, child: Text(p.label, style: const TextStyle(color: AppColors.textPrimary))))
                  .toList(),
              onChanged: (value) => setState(() => _purpose = value ?? PassPurpose.personal),
            ),
            const SizedBox(height: 14),
            PassValidityFields(
              key: ValueKey(_validityKey),
              initialValue: _validity,
              onChanged: (value) => _validity = value,
            ),
            const SizedBox(height: 24),
            AppButton(text: "Create Visitor's Code", icon: Icons.qr_code_rounded, isLoading: _isSaving, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

/// The admin's "Issue Code" page.
class IssuePassScreen extends StatelessWidget {
  const IssuePassScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Issue Visitor Code')),
      body: SafeArea(child: IssuePassForm(forAdmin: true, onIssued: () => Navigator.pop(context, true))),
    );
  }
}
