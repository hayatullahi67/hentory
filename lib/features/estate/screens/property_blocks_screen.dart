import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../models/estate_models.dart';

/// Where the estate admin uploads the streets and houses residents pick from.
class PropertyBlocksScreen extends StatefulWidget {
  const PropertyBlocksScreen({super.key});

  @override
  State<PropertyBlocksScreen> createState() => _PropertyBlocksScreenState();
}

class _PropertyBlocksScreenState extends State<PropertyBlocksScreen> {
  void _showAddHouseSheet(BuildContext context) {
    final service = EstateService.instance;
    final formKey = GlobalKey<FormState>();
    final streetController = TextEditingController(
      text: service.streets.isNotEmpty ? service.streets.first : '',
    );
    final housesController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const Text(
                      'Add Street & Houses',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Residents choose from these when they register.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),

                    // Street Name Input
                    TextFormField(
                      controller: streetController,
                      decoration: const InputDecoration(
                        labelText: 'Street Name',
                        hintText: 'Existing or new, e.g. Block E',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter street name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // House Numbers Input
                    TextFormField(
                      controller: housesController,
                      decoration: const InputDecoration(
                        labelText: 'House Numbers',
                        hintText: 'e.g. House 5, House 6, House 7',
                        helperText: 'Separate several houses with commas',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter at least one house number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Action buttons
                    ElevatedButton(
                      onPressed: () {
                        if (formKey.currentState!.validate()) {
                          final streetName = streetController.text.trim();
                          final added = service.addHouses(
                            streetName,
                            housesController.text.split(','),
                          );

                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                added > 0
                                    ? '$added house${added == 1 ? '' : 's'} added to $streetName.'
                                    : 'Those houses already exist on $streetName.',
                              ),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: added > 0 ? AppColors.success : AppColors.pending,
                            ),
                          );
                        }
                      },
                      child: const Text('Save Houses'),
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

  @override
  Widget build(BuildContext context) {
    final service = EstateService.instance;

    return AnimatedBuilder(
      animation: service,
      builder: (context, child) {
        final streets = service.streets;

        return DefaultTabController(
          key: ValueKey(streets.length),
          length: streets.length,
          child: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
              title: const Text('Streets & Houses'),
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: AppColors.primaryGold,
                labelColor: AppColors.primaryGold,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                tabs: streets.map((s) => Tab(text: s)).toList(),
              ),
            ),
            body: SafeArea(
              child: TabBarView(
                physics: const BouncingScrollPhysics(),
                children: streets.map((s) => _buildStreetList(service, s)).toList(),
              ),
            ),
            floatingActionButton: FloatingActionButton(
              onPressed: () => _showAddHouseSheet(context),
              backgroundColor: AppColors.primaryGold,
              child: const Icon(Icons.add_home_work_rounded, color: Colors.white),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStreetList(EstateService service, String street) {
    final houses = service.housesOn(street);

    if (houses.isEmpty) {
      return const Center(
        child: Text(
          'No houses uploaded on this street yet.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20.0),
      itemCount: houses.length,
      itemBuilder: (context, index) {
        final house = houses[index];
        final occupants = service.residentsOf(house);
        final isOccupied = occupants.isNotEmpty;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isOccupied
                    ? AppColors.primaryGold.withValues(alpha: 0.1)
                    : AppColors.textMuted.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.home_rounded,
                color: isOccupied ? AppColors.primaryGold : AppColors.textMuted,
                size: 20,
              ),
            ),
            title: Text(
              house.houseNumber,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            subtitle: Text(
              isOccupied
                  ? 'Occupant: ${occupants.map((r) => r.fullName).join(', ')}'
                  : 'Status: Vacant',
              style: TextStyle(
                fontSize: 12,
                color: isOccupied ? AppColors.textSecondary : AppColors.textMuted,
              ),
            ),
            trailing: StatusBadge.custom(
              text: isOccupied ? 'Occupied' : 'Vacant',
              color: isOccupied ? AppColors.success : AppColors.textMuted,
            ),
          ),
        );
      },
    );
  }
}
