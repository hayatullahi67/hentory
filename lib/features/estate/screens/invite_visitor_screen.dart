import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../../../core/services/account_service.dart';
import '../models/estate_models.dart';
import '../widgets/pass_validity_fields.dart';

class InviteVisitorScreen extends StatefulWidget {
  /// When true the estate admin is issuing the code and picks the destination house.
  final bool issuedByAdmin;

  const InviteVisitorScreen({super.key, this.issuedByAdmin = false});

  @override
  State<InviteVisitorScreen> createState() => _InviteVisitorScreenState();
}

class _InviteVisitorScreenState extends State<InviteVisitorScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  PassValidity _validity = PassValidity.defaultFor(DateTime.now());
  String _selectedPurpose = 'Personal';
  String? _selectedStreet;
  EstateHouseModel? _selectedHouse;
  bool _isLoading = false;

  final List<String> _purposes = ['Personal', 'Delivery', 'Maintenance', 'Other'];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _generatePass() {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          final service = EstateService.instance;
          final String issuer;
          final String hostName;
          final String houseAddress;

          if (widget.issuedByAdmin) {
            final house = _selectedHouse!;
            final occupants = service.residentsOf(house);
            issuer = AccountService.instance.nameForRole(
              UserRole.estateAdmin,
              fallback: 'Estate Admin',
            );
            hostName = occupants.isNotEmpty ? occupants.first.fullName : 'Estate Management';
            houseAddress = house.address;
          } else {
            issuer = AccountService.instance.nameForRole(
              UserRole.resident,
              fallback: 'Ola Oladimeji',
            );
            hostName = issuer;
            houseAddress = 'Block B, House 24';
          }

          // Adds the pass to the reactive service state
          final newPass = service.issuePass(
            visitorName: _nameController.text.trim(),
            phone: _phoneController.text.trim(),
            hostName: hostName,
            houseAddress: houseAddress,
            purpose: _selectedPurpose,
            createdBy: issuer,
            createdByRole: widget.issuedByAdmin ? 'Estate Admin' : 'Resident',
            validFrom: _validity.validFrom,
            validTo: _validity.validTo,
          );

          // Display Generated pass modal previews
          _showCreatedPassModal(newPass);
        }
      });
    }
  }

  void _showCreatedPassModal(VisitorPassModel pass) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      builder: (context) {
        return PopScope(
          canPop: false,
          child: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: 54,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Access Pass Generated!',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),

                    PassCard(
                      title: 'Visitor Entry Pass',
                      tokenCode: pass.tokenCode,
                      status: pass.status,
                      details: {
                        'Visitor': pass.visitorName,
                        if (pass.phone.isNotEmpty) 'Phone': pass.phone,
                        'Host': pass.hostName,
                        'Address': pass.houseAddress,
                        'Purpose': pass.purpose,
                        'Valid': pass.validUntil,
                        'Issued By': '${pass.issuer} (${pass.createdByRole})',
                      },
                      onShare: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Sharing pass code "${pass.tokenCode}" via WhatsApp/SMS...'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppColors.primaryGold,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    AppButton(
                      text: 'Done & Return',
                      onPressed: () {
                        Navigator.pop(context); // Close sheet
                        Navigator.pop(context); // Return to Dashboard
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  // Destination pickers shown only when the admin issues the code
  Widget _buildDestinationFields() {
    final service = EstateService.instance;
    final houses = _selectedStreet == null
        ? <EstateHouseModel>[]
        : service.housesOn(_selectedStreet!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFieldLabel('Destination Street'),
        DropdownButtonFormField<String>(
          initialValue: _selectedStreet,
          isExpanded: true,
          hint: const Text('Select street'),
          dropdownColor: AppColors.surfaceElevated,
          items: service.streets.map((s) {
            return DropdownMenuItem(value: s, child: Text(s));
          }).toList(),
          onChanged: (val) {
            setState(() {
              _selectedStreet = val;
              _selectedHouse = null;
            });
          },
          validator: (v) => v == null ? 'Select the street' : null,
        ),
        const SizedBox(height: 18),
        _buildFieldLabel('Destination House'),
        DropdownButtonFormField<EstateHouseModel>(
          key: ValueKey(_selectedStreet),
          initialValue: _selectedHouse,
          isExpanded: true,
          hint: Text(_selectedStreet == null ? 'Select a street first' : 'Select house'),
          dropdownColor: AppColors.surfaceElevated,
          items: houses.map((h) {
            return DropdownMenuItem(value: h, child: Text(h.houseNumber));
          }).toList(),
          onChanged: (val) => setState(() => _selectedHouse = val),
          validator: (v) => v == null ? 'Select the house' : null,
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(widget.issuedByAdmin ? 'Issue Visitor Code' : 'Invite Visitor'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),

                // Visitor Name Input
                AppTextField(
                  labelText: 'Visitor Full Name',
                  hintText: 'e.g. Alice Smith',
                  controller: _nameController,
                  prefixIcon: Icons.person_outline_rounded,
                  validator: (v) => v!.trim().isEmpty ? 'Visitor Name is required' : null,
                ),
                const SizedBox(height: 18),

                // Visitor Phone Input
                AppTextField(
                  labelText: 'Visitor Phone Number (Optional)',
                  hintText: 'e.g. +234 803 ...',
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icons.phone_android_rounded,
                ),
                const SizedBox(height: 18),

                if (widget.issuedByAdmin) _buildDestinationFields(),

                // Date of Visit and time window
                PassValidityFields(
                  initialValue: _validity,
                  onChanged: (value) => _validity = value,
                ),
                const SizedBox(height: 24),

                // Purpose of Visit Dropdown
                const Text(
                  'Purpose of Visit',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedPurpose,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  items: _purposes.map((p) {
                    return DropdownMenuItem(value: p, child: Text(p));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedPurpose = val;
                      });
                    }
                  },
                ),
                const SizedBox(height: 40),

                // Generate trigger button in scroll view to handle keyboard popups
                AppButton(
                  text: 'Generate Access Pass',
                  isLoading: _isLoading,
                  onPressed: _generatePass,
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
