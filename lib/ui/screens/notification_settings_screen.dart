import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../models/user_profile.dart';
import '../../providers/user_profile_provider.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  late NotificationSettings _tempSettings;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<UserProfileProvider>();
    _tempSettings = provider.profile?.notificationSettings ?? NotificationSettings();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
        backgroundColor: theme.colorScheme.surface,
        actions: [
          if (_hasChanges)
            Consumer<UserProfileProvider>(
              builder: (context, provider, child) {
                return TextButton(
                  onPressed: provider.isUpdating ? null : _saveSettings,
                  child: provider.isUpdating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save'),
                );
              },
            ),
        ],
      ),
      body: Consumer<UserProfileProvider>(
        builder: (context, provider, child) {
          if (provider.errorMessage != null) {
            return _buildErrorState(context, provider);
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (provider.updateState == ProfileUpdateState.success) ...[
                  _buildSuccessMessage(context),
                  const SizedBox(height: 16),
                ],

                _buildGeneralNotifications(context),
                const SizedBox(height: 24),

                _buildReminderSettings(context),
                const SizedBox(height: 24),

                _buildReminderTimes(context),
                const SizedBox(height: 100),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, UserProfileProvider provider) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load settings',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              provider.errorMessage!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => provider.clearError(),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessMessage(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: Colors.green),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Notification settings updated successfully!',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.green.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneralNotifications(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'General Notifications',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Control which types of notifications you receive',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),

            _buildNotificationToggle(
              icon: Icons.trending_up,
              title: 'Goal Achievement',
              subtitle: 'Get notified when you reach your daily goals',
              value: _tempSettings.goalAchievementNotifications,
              onChanged: (value) => _updateSetting((settings) => 
                settings.copyWith(goalAchievementNotifications: value)),
            ),

            const Divider(),

            _buildNotificationToggle(
              icon: Icons.analytics,
              title: 'Weekly Progress Reports',
              subtitle: 'Receive weekly summaries of your progress',
              value: _tempSettings.weeklyProgressReports,
              onChanged: (value) => _updateSetting((settings) => 
                settings.copyWith(weeklyProgressReports: value)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderSettings(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reminders',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Set up reminders to help you stay on track',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),

            _buildNotificationToggle(
              icon: Icons.local_fire_department,
              title: 'Daily Calorie Reminders',
              subtitle: 'Remind me about my daily calorie goals',
              value: _tempSettings.dailyCalorieReminders,
              onChanged: (value) => _updateSetting((settings) => 
                settings.copyWith(dailyCalorieReminders: value)),
            ),

            const Divider(),

            _buildNotificationToggle(
              icon: Icons.restaurant,
              title: 'Meal Logging Reminders',
              subtitle: 'Remind me to log my meals',
              value: _tempSettings.mealLoggingReminders,
              onChanged: (value) => _updateSetting((settings) => 
                settings.copyWith(mealLoggingReminders: value)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderTimes(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reminder Times',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose when you want to receive reminders',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),

            // Calorie Reminder Time
            _buildTimePickerTile(
              icon: Icons.local_fire_department,
              title: 'Calorie Reminder Time',
              subtitle: 'When to remind about daily calorie goals',
              time: _tempSettings.calorieReminderTime,
              enabled: _tempSettings.dailyCalorieReminders,
              onTimeChanged: (time) => _updateSetting((settings) => 
                settings.copyWith(calorieReminderTime: time)),
            ),

            const Divider(),

            // Meal Reminder Time
            _buildTimePickerTile(
              icon: Icons.restaurant,
              title: 'Meal Reminder Time',
              subtitle: 'When to remind about logging meals',
              time: _tempSettings.mealReminderTime,
              enabled: _tempSettings.mealLoggingReminders,
              onTimeChanged: (time) => _updateSetting((settings) => 
                settings.copyWith(mealReminderTime: time)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationToggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(
            icon,
            size: 24,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildTimePickerTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String time,
    required bool enabled,
    required ValueChanged<String> onTimeChanged,
  }) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(
            icon,
            size: 24,
            color: enabled ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: enabled ? null : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: enabled ? () => _selectTime(context, time, onTimeChanged) : null,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: enabled 
                    ? theme.colorScheme.primaryContainer
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.access_time,
                    size: 16,
                    color: enabled 
                        ? theme.colorScheme.onPrimaryContainer
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatTime(time),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: enabled 
                          ? theme.colorScheme.onPrimaryContainer
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _updateSetting(NotificationSettings Function(NotificationSettings) updater) {
    setState(() {
      _tempSettings = updater(_tempSettings);
      _hasChanges = true;
    });
  }

  Future<void> _selectTime(BuildContext context, String currentTime, ValueChanged<String> onTimeChanged) async {
    final timeParts = currentTime.split(':');
    final initialTime = TimeOfDay(
      hour: int.parse(timeParts[0]),
      minute: int.parse(timeParts[1]),
    );

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (selectedTime != null) {
      final timeString = '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}';
      onTimeChanged(timeString);
    }
  }

  String _formatTime(String time) {
    final timeParts = time.split(':');
    final hour = int.parse(timeParts[0]);
    final minute = int.parse(timeParts[1]);
    
    final timeOfDay = TimeOfDay(hour: hour, minute: minute);
    return timeOfDay.format(context);
  }

  void _saveSettings() {
    final provider = context.read<UserProfileProvider>();
    provider.updateNotificationSettings(_tempSettings);
    
    setState(() {
      _hasChanges = false;
    });

    // Show success message and navigate back after a delay
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        context.pop();
      }
    });
  }

  @override
  void dispose() {
    // Auto-save if there are unsaved changes
    if (_hasChanges) {
      final provider = context.read<UserProfileProvider>();
      provider.updateNotificationSettings(_tempSettings);
    }
    super.dispose();
  }
}