import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/diet_plan_models.dart';
import '../../data/stores/diet_plan_store.dart';
import '../../router/app_routes.dart';


class EditDietPlanScreen extends StatefulWidget {
  final String id;
  final String planId;

  const EditDietPlanScreen({super.key, required this.id, required this.planId});

  @override
  _EditDietPlanScreenState createState() => _EditDietPlanScreenState();
}

class _EditDietPlanScreenState extends State<EditDietPlanScreen> {
  late Future<DietPlan?> _planFuture;
  final _store = DietPlanStore();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeStore();
    _planFuture = _loadPlan();
  }

  Future<void> _initializeStore() async {
    await _store.initialize();
  }

  Future<DietPlan?> _loadPlan() async {
    final result = await _store.read(widget.planId);
    if (result.isSuccess) {
      return result.data;
    }
    return null;
  }

  Future<void> _savePlan() async {
    setState(() => _isLoading = true);

    // TODO: Implement save logic
    await Future.delayed(const Duration(milliseconds: 500));

    setState(() => _isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Plan saved successfully')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Diet Plan'),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(),
            )
          else
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _savePlan,
            ),
        ],
      ),
      body: FutureBuilder<DietPlan?>(
        future: _planFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || snapshot.data == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Error loading diet plan'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.go(AppRoutes.dietPlans),
                    child: const Text('Back to List'),
                  ),
                ],
              ),
            );
          }

          final plan = snapshot.data!;
          final String durationText;

          if (plan.endDate != null) {
            final days = plan.endDate!.difference(plan.startDate).inDays;
            durationText = '$days days';
          } else {
            durationText = 'Ongoing';
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FIXED: headline6 → titleLarge
                Text(
                  'Editing: ${plan.name}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                // FIXED: caption → bodySmall
                Text(
                  'ID: ${widget.planId}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 32),
                // Add your form fields here
                // For example:
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // FIXED: subtitle1 → titleMedium
                        Text(
                          'Plan Details',
                          style:
                              Theme.of(context).textTheme.titleMedium!.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                            'Goal: ${plan.type.name.replaceAll(RegExp(r'([A-Z])'), ' \$1')}'),
                        const SizedBox(height: 8),

                        Text('Duration: $durationText'),
                        const SizedBox(height: 8),
                        Text('Created: ${plan.createdAt.toString()}'),
                        const SizedBox(height: 8),
                        Text('Active: ${plan.isActive ? 'Yes' : 'No'}'),
                      ],
                    ),
                  ),
                ),
                // Add more sections as needed
                const SizedBox(height: 24),
                // Example form fields for editing:
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Edit Plan Name',
                          style:
                              Theme.of(context).textTheme.titleMedium!.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          initialValue: plan.name,
                          decoration: const InputDecoration(
                            labelText: 'Plan Name',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            // Update plan name
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          initialValue: plan.description,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 3,
                          onChanged: (value) {
                            // Update description
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
