import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../data/estate_api.dart';
import '../data/estate_models.dart';
import '../widgets/estate_ui.dart';

/// Turns what the admin typed into house numbers: commas separate them, and
/// "1-20" means every number from 1 to 20. "House 3, 5-7, Flat B" gives
/// House 3, 5, 6, 7 and Flat B.
List<String> parseHouseNumbers(String text) {
  final result = <String>[];
  for (final part in text.split(RegExp(r'[,\n]'))) {
    final value = part.trim();
    if (value.isEmpty) continue;
    final range = RegExp(r'^(\d+)\s*-\s*(\d+)$').firstMatch(value);
    if (range != null) {
      final start = int.parse(range.group(1)!);
      final end = int.parse(range.group(2)!);
      if (end >= start && end - start < 500) {
        for (var n = start; n <= end; n++) {
          result.add('$n');
        }
        continue;
      }
    }
    result.add(value);
  }
  return result.toSet().toList();
}

/// The estate's streets and houses. Residents pick from these when they sign
/// up, so they must exist first.
class StreetsHousesScreen extends StatefulWidget {
  const StreetsHousesScreen({super.key});

  @override
  State<StreetsHousesScreen> createState() => _StreetsHousesScreenState();
}

class _StreetsHousesScreenState extends State<StreetsHousesScreen> {
  List<EstateStreet>? _streets;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final streets = await EstateApi.instance.streets();
      if (mounted) {
        setState(() {
          _streets = streets;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  /// Asks for a street name and/or house numbers. Returns (name, houses).
  Future<(String, List<String>)?> _askStreet({EstateStreet? street}) {
    final nameController = TextEditingController();
    final housesController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final addingHouses = street != null;
    return showModalBottomSheet<(String, List<String>)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                addingHouses ? 'Add Houses to ${street.name}' : 'Add a Street',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 16),
              if (!addingHouses) ...[
                AppTextField(
                  labelText: 'Street Name',
                  hintText: 'e.g. Palm Avenue or Block B',
                  controller: nameController,
                  validator: (v) => (v ?? '').trim().isEmpty ? 'Enter the street name' : null,
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                controller: housesController,
                minLines: 2,
                maxLines: 4,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  labelText: addingHouses ? 'House Numbers' : 'House Numbers (optional)',
                  hintText: 'e.g. 1-20, 22, Flat A',
                  alignLabelWithHint: true,
                ),
                validator: (v) => addingHouses && parseHouseNumbers(v ?? '').isEmpty ? 'Enter at least one house' : null,
              ),
              const SizedBox(height: 6),
              const Text(
                'Separate with commas. "1-20" adds houses 1 to 20 in one go.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              AppButton(
                text: addingHouses ? 'Add Houses' : 'Add Street',
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;
                  Navigator.pop(context, (nameController.text.trim(), parseHouseNumbers(housesController.text)));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addStreet() async {
    final answer = await _askStreet();
    if (answer == null) return;
    try {
      await EstateApi.instance.addStreet(answer.$1, houses: answer.$2);
      if (!mounted) return;
      showSuccessSnack(context, '${answer.$1} added${answer.$2.isEmpty ? '' : ' with ${answer.$2.length} houses'}.');
      _load();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<void> _addHouses(EstateStreet street) async {
    final answer = await _askStreet(street: street);
    if (answer == null) return;
    try {
      final (added, skipped) = await EstateApi.instance.addHouses(street.id, answer.$2);
      if (!mounted) return;
      showSuccessSnack(context, '$added house${added == 1 ? '' : 's'} added${skipped > 0 ? ', $skipped already existed' : ''}.');
      _load();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<void> _deleteHouse(EstateHouse house) async {
    final sure = await confirmAction(context, title: 'Remove House', message: 'Remove ${house.number}?', confirmLabel: 'Remove');
    if (!sure) return;
    try {
      await EstateApi.instance.deleteHouse(house.id);
      if (mounted) showSuccessSnack(context, '${house.number} removed.');
      _load();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<void> _deleteStreet(EstateStreet street) async {
    final sure = await confirmAction(
      context,
      title: 'Remove Street',
      message: 'Remove ${street.name} and its ${street.houses.length} houses? This only works when nobody lives there.',
      confirmLabel: 'Remove',
    );
    if (!sure) return;
    try {
      await EstateApi.instance.deleteStreet(street.id);
      if (mounted) showSuccessSnack(context, '${street.name} removed.');
      _load();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final streets = _streets;
    final houseCount = streets?.fold<int>(0, (sum, s) => sum + s.houses.length) ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Streets & Houses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addStreet,
        backgroundColor: AppColors.brandRed,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_road_rounded),
        label: const Text('Add Street'),
      ),
      body: RefreshIndicator(
        color: AppColors.brandRed,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          children: [
            const Text(
              'Residents choose their street and house from this list when they sign up.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            if (streets == null && _error != null)
              EmptyState.error(_error!, onRetry: _load)
            else if (streets == null)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: AppColors.brandRed)))
            else if (streets.isEmpty)
              EmptyState(
                icon: Icons.add_road_rounded,
                title: 'No streets yet',
                message: 'Add your first street and its houses so residents can sign up.',
                actionLabel: 'Add Street',
                onAction: _addStreet,
              )
            else ...[
              SectionLabel('${streets.length} STREET${streets.length == 1 ? '' : 'S'} • $houseCount HOUSE${houseCount == 1 ? '' : 'S'}'),
              for (final street in streets)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ExpansionTile(
                    shape: const Border(),
                    leading: const Icon(Icons.signpost_rounded, color: AppColors.brandRed),
                    title: Text(street.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      '${street.houses.length} houses • ${street.occupied} occupied',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    children: [
                      if (street.houses.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text('No houses on this street yet.', style: TextStyle(color: AppColors.textSecondary)),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final house in street.houses)
                              InputChip(
                                label: Text(house.number),
                                avatar: house.residentCount > 0 ? const Icon(Icons.person_rounded, size: 16, color: AppColors.success) : null,
                                onDeleted: house.residentCount > 0 ? null : () => _deleteHouse(house),
                                tooltip: house.residentCount > 0 ? '${house.residentCount} resident(s)' : 'Empty',
                              ),
                          ],
                        ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () => _addHouses(street),
                            icon: const Icon(Icons.add_home_rounded, color: AppColors.brandRed),
                            label: const Text('Add houses', style: TextStyle(color: AppColors.brandRed)),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => _deleteStreet(street),
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                            label: const Text('Remove street', style: TextStyle(color: AppColors.error)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
