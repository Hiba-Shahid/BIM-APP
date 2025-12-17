import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/diet_plan_models.dart';
import '../../data/stores/diet_plan_store.dart';
import '../../router/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../widgets/enhanced_widgets.dart';

class DietPlanScreen extends StatefulWidget {
  const DietPlanScreen({super.key});

  @override
  State<DietPlanScreen> createState() => _DietPlanScreenState();
}

class _DietPlanScreenState extends State<DietPlanScreen> {
  final DietPlanStore _dietPlanStore = DietPlanStore();
  List<DietPlan> _dietPlans = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _isDeleting = false;
  bool _isDuplicating = false;
  bool _isTogglingActive = false;

  @override
  void initState() {
    super.initState();
    _initializeAndLoadPlans();
  }

  Future<void> _initializeAndLoadPlans() async {
    try {
      await _dietPlanStore.initialize();
      await _loadDietPlans(); // Fixed: Changed from recursive call
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load diet plans: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadDietPlans() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // TODO: Replace with actual user ID from your authentication system
      // Example if using Firebase Auth:
      // final user = FirebaseAuth.instance.currentUser;
      // final userId = user?.uid ?? 'anonymous';
      
      const String userId = 'current_user'; // Replace with actual user ID

      final result = await _dietPlanStore.list(
        filters: {'userId': userId},
      );
      
      if (!mounted) return;
      
      if (result.success && result.data != null) {
        // Sort plans: active first, then AI-generated, then by date
        final sortedPlans = List<DietPlan>.from(result.data!)
          ..sort((a, b) {
            if (a.isActive && !b.isActive) return -1;
            if (!a.isActive && b.isActive) return 1;
            if (a.isAiGenerated && !b.isAiGenerated) return -1;
            if (!a.isAiGenerated && b.isAiGenerated) return 1;
            return b.createdAt.compareTo(a.createdAt);
          });

        setState(() {
          _dietPlans = sortedPlans;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = result.error ?? 'Failed to load diet plans';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Error loading diet plans: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteDietPlan(String planId) async {
    if (_isDeleting) return;
    
    setState(() => _isDeleting = true);
    
    try {
      final result = await _dietPlanStore.delete(planId);
      if (result.success) {
        await _loadDietPlans();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Diet plan deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete plan: ${result.error}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting plan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  Future<void> _toggleActivePlan(DietPlan plan) async {
    if (_isTogglingActive) return;
    
    setState(() => _isTogglingActive = true);
    
    try {
      const String userId = 'current_user'; // Replace with actual user ID
      final isActivating = !plan.isActive;

      if (isActivating) {
        // Activate this plan - this will deactivate others and set it as active
        final setActiveResult = await _dietPlanStore.setActivePlan(userId, plan.id);
        
        if (setActiveResult.success) {
          await _loadDietPlans();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Plan activated successfully'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to activate plan: ${setActiveResult.error}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } else {
        // Deactivate this plan
        final updatedPlan = plan.copyWith(isActive: false);
        final result = await _dietPlanStore.update(updatedPlan);
        
        if (result.success) {
          // Check if this was the active plan and clear it if so
          final activePlanResult = await _dietPlanStore.getActivePlan(userId);
          if (activePlanResult.isSuccess && 
              activePlanResult.data != null && 
              activePlanResult.data!.id == plan.id) {
            // Clear the active plan key since we're deactivating the active plan
            await _dietPlanStore.clearActivePlan(userId);
          }
          
          await _loadDietPlans();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Plan deactivated successfully'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to deactivate plan: ${result.error}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating plan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isTogglingActive = false);
      }
    }
  }

  void _navigateToAIPlanCreation() {
    context.push(AppRoutes.aiDietPlan);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (!didPop) {
          // Handle system back button
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.home);
          }
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
        title: const Text(
          'Diet Plans',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              // Navigate to home if there's no route to pop
              context.go(AppRoutes.home);
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadDietPlans,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // AI Plan Button
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            child: FloatingActionButton(
              onPressed: _navigateToAIPlanCreation,
              backgroundColor: AppColors.primary,
              tooltip: 'Create AI Diet Plan',
              child: const Icon(Icons.auto_awesome, color: Colors.white),
            ),
          ),
          // Regular Create Button
          FloatingActionButton.extended(
            onPressed: () {
              context.push(AppRoutes.createDietPlan);
            },
            label: const Text('Create Plan'),
            icon: const Icon(Icons.add),
            backgroundColor: AppColors.primary,
            tooltip: 'Create Manual Plan',
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _dietPlans.isEmpty) {
      return _buildSkeletonLoading();
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red[300],
              ),
              const SizedBox(height: 16),
              const Text(
                'Oops! Something went wrong',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: const TextStyle(fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _loadDietPlans,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_dietPlans.isEmpty) {
      return SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: MediaQuery.of(context).size.height * 0.1),
              LoadingAnimations.emptyStateAnimation(
                message: 'No diet plans found',
              ),
              const SizedBox(height: 24),
              const Text(
                'No Diet Plans Yet',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Create your first diet plan to start tracking your nutrition goals',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 32),
              Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: _navigateToAIPlanCreation,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Create AI Plan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () {
                      context.push(AppRoutes.createDietPlan);
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Create Manual Plan'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // Stats Header
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                count: _dietPlans.length,
                label: 'Total Plans',
                icon: Icons.list,
              ),
              _buildStatItem(
                count: _dietPlans.where((p) => p.isActive).length,
                label: 'Active',
                icon: Icons.check_circle,
              ),
              _buildStatItem(
                count: _dietPlans.where((p) => p.isAiGenerated).length,
                label: 'AI Generated',
                icon: Icons.auto_awesome,
              ),
            ],
          ),
        ),

        // Plans List
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadDietPlans,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _dietPlans.length,
              itemBuilder: (context, index) {
                final plan = _dietPlans[index];
                return _buildDietPlanCard(plan);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSkeletonLoading() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Skeleton for badges
              Container(
                height: 24,
                width: 100,
                color: Colors.grey[200],
                margin: const EdgeInsets.only(bottom: 12),
              ),
              
              // Skeleton for title
              Container(
                height: 20,
                width: 200,
                color: Colors.grey[200],
                margin: const EdgeInsets.only(bottom: 8),
              ),
              
              // Skeleton for description
              Container(
                height: 16,
                width: double.infinity,
                color: Colors.grey[200],
                margin: const EdgeInsets.only(bottom: 12),
              ),
              
              const SizedBox(height: 16),
              
              // Skeleton for stats chips
              Row(
                children: List.generate(
                  3,
                  (_) => Expanded(
                    child: Container(
                      height: 32,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      color: Colors.grey[200],
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Skeleton for progress bar
              Container(
                height: 6,
                width: double.infinity,
                color: Colors.grey[200],
                margin: const EdgeInsets.only(bottom: 4),
              ),
              
              // Skeleton for progress text
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    height: 12,
                    width: 80,
                    color: Colors.grey[200],
                  ),
                  Container(
                    height: 12,
                    width: 40,
                    color: Colors.grey[200],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatItem({
    required int count,
    required String label,
    required IconData icon,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        const SizedBox(height: 8),
        Text(
          count.toString(),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildDietPlanCard(DietPlan plan) {
    final daysWithMeals = plan.days.where((day) => day.meals.isNotEmpty).length;
    final totalMeals =
        plan.days.fold<int>(0, (sum, day) => sum + day.meals.length);
    final isAiGenerated = plan.isAiGenerated;
    final isActive = plan.isActive;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () {
          if (isAiGenerated) {
            _navigateToAIMealDetail(plan);
          } else {
            context.push('${AppRoutes.editDietPlan}/${plan.id}');
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: isActive
                ? Border.all(color: AppColors.primary, width: 2)
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with badges
                Row(
                  children: [
                    if (isActive)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle,
                                size: 12, color: Colors.green[800]),
                            const SizedBox(width: 4),
                            Text(
                              'Active',
                              style: TextStyle(
                                color: Colors.green[800],
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (isAiGenerated) ...[
                      if (isActive) const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.deepPurple[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome,
                              size: 12,
                              color: Colors.deepPurple[800],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'AI Generated',
                              style: TextStyle(
                                color: Colors.deepPurple[800],
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const Spacer(),
                    PopupMenuButton<String>(
                      onSelected: (value) async {
                        switch (value) {
                          case 'edit':
                            context
                                .push('${AppRoutes.editDietPlan}/${plan.id}');
                            break;
                          case 'toggle_active':
                            await _toggleActivePlan(plan);
                            break;
                          case 'duplicate':
                            _duplicatePlan(context, plan);
                            break;
                          case 'delete':
                            _showDeleteConfirmDialog(plan);
                            break;
                          case 'view_meals':
                            _viewDietPlanMeals(context, plan);
                            break;
                        }
                      },
                      itemBuilder: (BuildContext context) => [
                        const PopupMenuItem<String>(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        PopupMenuItem<String>(
                          value: 'toggle_active',
                          child: Row(
                            children: [
                              Icon(isActive ? Icons.pause : Icons.play_arrow),
                              const SizedBox(width: 8),
                              Text(isActive ? 'Deactivate' : 'Activate'),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'duplicate',
                          child: Row(
                            children: [
                              Icon(Icons.copy),
                              SizedBox(width: 8),
                              Text('Duplicate'),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'view_meals',
                          child: Row(
                            children: [
                              Icon(Icons.restaurant_menu),
                              SizedBox(width: 8),
                              Text('View Meals'),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Delete',
                                  style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Plan Name and Description
                Text(
                  plan.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (plan.description != null &&
                    plan.description!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    plan.description!,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],

                const SizedBox(height: 16),

                // Stats Row
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildInfoChip(
                      icon: Icons.calendar_today,
                      label: '${plan.days.length} days',
                    ),
                    _buildInfoChip(
                      icon: Icons.restaurant,
                      label: '$totalMeals meals',
                    ),
                    _buildInfoChip(
                      icon: Icons.local_fire_department,
                      label:
                          '${plan.nutritionTargets.dailyCalories?.toInt() ?? 0} cal/day',
                    ),
                    if (plan.nutritionTargets.dailyProtein != null)
                      _buildInfoChip(
                        icon: Icons.fitness_center,
                        label:
                            '${plan.nutritionTargets.dailyProtein!.toInt()}g protein',
                      ),
                  ],
                ),

                if (plan.days.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Progress',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '${((daysWithMeals / plan.days.length) * 100).toInt()}%',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: daysWithMeals / plan.days.length,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation<Color>(
                          plan.isActive ? AppColors.primary : Colors.grey[400]!,
                        ),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$daysWithMeals of ${plan.days.length} days planned',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 8),

                // Footer with date
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: Colors.grey[500],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Created ${_formatDate(plan.createdAt)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                    const Spacer(),
                    if (plan.updatedAt != plan.createdAt)
                      Text(
                        'Updated ${_formatDate(plan.updatedAt)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.grey[200]!,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: Colors.grey[600],
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? 'week' : 'weeks'} ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? 'year' : 'years'} ago';
    }
  }

  void _showDeleteConfirmDialog(DietPlan plan) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.delete_outline, color: Colors.red),
              SizedBox(width: 12),
              Text('Delete Diet Plan'),
            ],
          ),
          content: Text(
            'Are you sure you want to delete "${plan.name}"? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: _isDeleting
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      _deleteDietPlan(plan.id);
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: _isDeleting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _duplicatePlan(BuildContext context, DietPlan plan) async {
    if (_isDuplicating) return;
    
    setState(() => _isDuplicating = true);
    
    try {
      final duplicate = plan.copyWith(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: '${plan.name} (Copy)',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isActive: false, // Duplicated plans should not be active by default
      );

      final result = await _dietPlanStore.create(duplicate);
      if (result.success) {
        await _loadDietPlans();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Plan duplicated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        throw Exception(result.error);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error duplicating plan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDuplicating = false);
      }
    }
  }

  void _viewDietPlanMeals(BuildContext context, DietPlan plan) {
    context.push('${AppRoutes.viewDietPlanMeals}/${plan.id}', extra: plan);
  }

  void _navigateToAIMealDetail(DietPlan plan) {
    context.push('${AppRoutes.aiDietPlanMealDetail}/${plan.id}', extra: plan);
  }

  @override
  void dispose() {
    // Clean up if needed
    super.dispose();
  }
}