import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/user_profile.dart';
import '../../providers/user_profile_provider.dart';
import '../widgets/primary_button.dart';
import '../widgets/labeled_text_field.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<UserProfileProvider>();
      if (provider.hasProfile) {
        provider.startEditing();
        _populateFields(provider.editingData);
      }
    });
  }

  void _populateFields(Map<String, dynamic> data) {
    _nameController.text = data['name']?.toString() ?? '';
    _emailController.text = data['email']?.toString() ?? '';
    _usernameController.text = data['username']?.toString() ?? '';
    _heightController.text = data['height']?.toString() ?? '';
    _weightController.text = data['weight']?.toString() ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: theme.colorScheme.surface,
        actions: [
          Consumer<UserProfileProvider>(
            builder: (context, provider, child) {
              return TextButton(
                onPressed: provider.isUpdating ? null : () => _saveProfile(provider),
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
          if (!provider.isEditing) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (provider.errorMessage != null) ...[
                    _buildErrorMessage(context, provider.errorMessage!),
                    const SizedBox(height: 16),
                  ],

                  if (provider.updateState == ProfileUpdateState.success) ...[
                    _buildSuccessMessage(context),
                    const SizedBox(height: 16),
                  ],

                  _buildProfilePictureSection(context, provider),
                  const SizedBox(height: 24),

                  _buildPersonalInfoSection(context, provider),
                  const SizedBox(height: 24),

                  _buildPhysicalInfoSection(context, provider),
                  const SizedBox(height: 24),

                  _buildPreferencesSection(context, provider),
                  const SizedBox(height: 32),

                  _buildActionButtons(context, provider),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildErrorMessage(BuildContext context, String message) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: theme.colorScheme.error),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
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
              'Profile updated successfully!',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.green.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfilePictureSection(BuildContext context, UserProfileProvider provider) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profile Picture',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            Center(
              child: Column(
                children: [
                  // Profile Picture Display
                  GestureDetector(
                    onTap: () => _showImagePickerDialog(context, provider),
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: theme.colorScheme.primary.withOpacity(0.1),
                        border: Border.all(
                          color: theme.colorScheme.primary,
                          width: 2,
                        ),
                      ),
                      child: provider.selectedImageFile != null
                          ? ClipOval(
                              child: Image.file(
                                provider.selectedImageFile!,
                                fit: BoxFit.cover,
                              ),
                            )
                          : (provider.profile?.profilePictureUrl != null
                              ? ClipOval(
                                  child: Image.network(
                                    provider.profile!.profilePictureUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Icon(
                                        Icons.person,
                                        size: 48,
                                        color: theme.colorScheme.primary,
                                      );
                                    },
                                  ),
                                )
                              : Icon(
                                  Icons.person,
                                  size: 48,
                                  color: theme.colorScheme.primary,
                                )),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Picture Actions
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _showImagePickerDialog(context, provider),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Change'),
                      ),
                      if (provider.selectedImageFile != null || provider.profile?.profilePictureUrl != null) ...[
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => provider.removeSelectedImage(),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Remove'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalInfoSection(BuildContext context, UserProfileProvider provider) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Personal Information',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            // Name Field
            LabeledTextField(
              label: 'Full Name *',
              controller: _nameController,
              errorText: provider.validationErrors['name'],
              onChanged: (value) => provider.updateEditingField('name', value),
            ),

            const SizedBox(height: 16),

            // Email Field
            LabeledTextField(
              label: 'Email *',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              errorText: provider.validationErrors['email'],
              onChanged: (value) => provider.updateEditingField('email', value),
            ),

            const SizedBox(height: 16),

            // Username Field
            LabeledTextField(
              label: 'Username',
              controller: _usernameController,
              hintText: '@username',
              onChanged: (value) => provider.updateEditingField('username', value),
            ),

            const SizedBox(height: 16),

            // Date of Birth
            _buildDateOfBirthField(context, provider),
          ],
        ),
      ),
    );
  }

  Widget _buildPhysicalInfoSection(BuildContext context, UserProfileProvider provider) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Physical Information',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            // Height Field
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: LabeledTextField(
                    label: 'Height *',
                    controller: _heightController,
                    keyboardType: TextInputType.number,
                    errorText: provider.validationErrors['height'],
                    onChanged: (value) {
                      final doubleValue = double.tryParse(value);
                      if (doubleValue != null) {
                        provider.updateEditingField('height', doubleValue);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildUnitDropdown<HeightUnit>(
                    label: 'Unit',
                    value: provider.editingData['preferredHeightUnit'] as HeightUnit? ?? HeightUnit.cm,
                    items: HeightUnit.values,
                    onChanged: (unit) {
                      provider.updateEditingField('preferredHeightUnit', unit);
                      _convertHeight(provider, unit!);
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Weight Field
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: LabeledTextField(
                    label: 'Weight *',
                    controller: _weightController,
                    keyboardType: TextInputType.number,
                    errorText: provider.validationErrors['weight'],
                    onChanged: (value) {
                      final doubleValue = double.tryParse(value);
                      if (doubleValue != null) {
                        provider.updateEditingField('weight', doubleValue);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildUnitDropdown<WeightUnit>(
                    label: 'Unit',
                    value: provider.editingData['preferredWeightUnit'] as WeightUnit? ?? WeightUnit.kg,
                    items: WeightUnit.values,
                    onChanged: (unit) {
                      provider.updateEditingField('preferredWeightUnit', unit);
                      _convertWeight(provider, unit!);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreferencesSection(BuildContext context, UserProfileProvider provider) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Preferences',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            // Diet Type
            _buildDietTypeDropdown(context, provider),
          ],
        ),
      ),
    );
  }

  Widget _buildDateOfBirthField(BuildContext context, UserProfileProvider provider) {
    final theme = Theme.of(context);
    final dateOfBirth = provider.editingData['dateOfBirth'] as DateTime?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Date of Birth',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _selectDateOfBirth(context, provider),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.outline),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  color: theme.colorScheme.onSurfaceVariant,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text(
                  dateOfBirth != null
                      ? '${dateOfBirth.day}/${dateOfBirth.month}/${dateOfBirth.year}'
                      : 'Select date',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: dateOfBirth != null
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUnitDropdown<T>({
    required String label,
    required T value,
    required List<T> items,
    required ValueChanged<T?> onChanged,
  }) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<T>(
          initialValue: value,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          items: items.map((item) {
            String displayText = '';
            if (item is HeightUnit) {
              displayText = item.symbol;
            } else if (item is WeightUnit) {
              displayText = item.symbol;
            }
            
            return DropdownMenuItem<T>(
              value: item,
              child: Text(displayText),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildDietTypeDropdown(BuildContext context, UserProfileProvider provider) {
    final theme = Theme.of(context);
    final dietType = provider.editingData['dietType'] as DietType? ?? DietType.regular;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Diet Type',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<DietType>(
          initialValue: dietType,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          items: DietType.values.map((type) {
            return DropdownMenuItem<DietType>(
              value: type,
              child: Text(type.displayName),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              provider.updateEditingField('dietType', value);
            }
          },
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context, UserProfileProvider provider) {
    return Column(
      children: [
        // Save Button
        SizedBox(
          width: double.infinity,
          child: PrimaryButton(
            text: 'Save Changes',
            onPressed: provider.isUpdating ? null : () => _saveProfile(provider),
            isLoading: provider.isUpdating,
            icon: Icons.save,
          ),
        ),
        const SizedBox(height: 12),

        // Cancel Button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: provider.isUpdating ? null : () => _cancelEditing(context, provider),
            child: const Text('Cancel'),
          ),
        ),
      ],
    );
  }

  void _showImagePickerDialog(BuildContext context, UserProfileProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.of(context).pop();
                provider.pickProfileImage(source: ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.of(context).pop();
                provider.pickProfileImage(source: ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel),
              title: const Text('Cancel'),
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  void _selectDateOfBirth(BuildContext context, UserProfileProvider provider) async {
    final currentDate = provider.editingData['dateOfBirth'] as DateTime? ?? DateTime.now();
    
    final date = await showDatePicker(
      context: context,
      initialDate: currentDate.isBefore(DateTime(2010)) ? DateTime(1990) : currentDate,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (date != null) {
      provider.updateEditingField('dateOfBirth', date);
    }
  }

  void _convertHeight(UserProfileProvider provider, HeightUnit newUnit) {
    final currentHeight = double.tryParse(_heightController.text);
    if (currentHeight == null) return;

    final currentUnit = provider.profile?.preferredHeightUnit ?? HeightUnit.cm;
    double newHeight;

    if (currentUnit == HeightUnit.cm && newUnit == HeightUnit.ft) {
      newHeight = currentHeight / 30.48; // cm to feet
    } else if (currentUnit == HeightUnit.ft && newUnit == HeightUnit.cm) {
      newHeight = currentHeight * 30.48; // feet to cm
    } else {
      newHeight = currentHeight;
    }

    _heightController.text = newHeight.toStringAsFixed(1);
    provider.updateEditingField('height', newHeight);
  }

  void _convertWeight(UserProfileProvider provider, WeightUnit newUnit) {
    final currentWeight = double.tryParse(_weightController.text);
    if (currentWeight == null) return;

    final currentUnit = provider.profile?.preferredWeightUnit ?? WeightUnit.kg;
    double newWeight;

    if (currentUnit == WeightUnit.kg && newUnit == WeightUnit.lbs) {
      newWeight = currentWeight * 2.20462; // kg to lbs
    } else if (currentUnit == WeightUnit.lbs && newUnit == WeightUnit.kg) {
      newWeight = currentWeight / 2.20462; // lbs to kg
    } else {
      newWeight = currentWeight;
    }

    _weightController.text = newWeight.toStringAsFixed(1);
    provider.updateEditingField('weight', newWeight);
  }

  void _saveProfile(UserProfileProvider provider) async {
    // Update all text fields in editing data
    provider.updateEditingField('name', _nameController.text);
    provider.updateEditingField('email', _emailController.text);
    provider.updateEditingField('username', _usernameController.text);
    
    final height = double.tryParse(_heightController.text);
    final weight = double.tryParse(_weightController.text);
    
    if (height != null) provider.updateEditingField('height', height);
    if (weight != null) provider.updateEditingField('weight', weight);

    await provider.saveProfile();

    if (provider.updateState == ProfileUpdateState.success && context.mounted) {
      // Show success message briefly, then go back
      Future.delayed(const Duration(seconds: 1), () {
        if (context.mounted) {
          context.pop();
        }
      });
    }
  }

  void _cancelEditing(BuildContext context, UserProfileProvider provider) {
    provider.cancelEditing();
    context.pop();
  }
}