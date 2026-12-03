// lib/screens/settings_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:odontobit/models/settings_data.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  // We'll use a local copy for editing and only update the "real" settings on save.
  late SettingsData _editableSettings;

  @override
  void initState() {
    super.initState();
    // Initialize our editable settings with the default (or loaded) values.
    _editableSettings = SettingsData.defaults();
  }

  void _saveSettings() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save(); // Triggers onSaved for all fields

      // --- TODO: Implement actual save logic ---
      // For example, save _editableSettings to SharedPreferences or a database.
      print('--- Settings Saved ---');
      print('Notifications: ${_editableSettings.enableNotifications}');
      print('Sound: ${_editableSettings.notificationSound}');
      print('Theme: ${_editableSettings.theme}');
      print('Timeout: ${_editableSettings.sessionTimeoutMinutes}');
      print('Clinic Name: ${_editableSettings.clinicName}');
      print('----------------------');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.green,
          content: Text('Settings saved successfully!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Settings',
              style: Theme
                  .of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionHeader('General'),
                        _buildTextField(
                          label: 'Clinic Name',
                          initialValue: _editableSettings.clinicName,
                          onSaved: (value) =>
                          _editableSettings.clinicName = value!,
                        ),
                        const SizedBox(height: 24),

                        _buildSectionHeader('Appearance'),
                        _buildDropdownField(
                          label: 'Theme',
                          value: _editableSettings.theme,
                          items: ['Light', 'Dark', 'System'],
                          onChanged: (value) =>
                              setState(() => _editableSettings.theme = value!),
                        ),
                        const SizedBox(height: 24),

                        _buildSectionHeader('Notifications'),
                        _buildToggleField(
                          label: 'Enable Notifications',
                          value: _editableSettings.enableNotifications,
                          onChanged: (value) =>
                              setState(() =>
                              _editableSettings.enableNotifications = value),
                        ),
                        const SizedBox(height: 16),
                        _buildDropdownField(
                          label: 'Notification Sound',
                          value: _editableSettings.notificationSound,
                          items: ['Default', 'Chime', 'Alert', 'None'],
                          onChanged: (value) =>
                              setState(() =>
                              _editableSettings.notificationSound = value!),
                        ),
                        const SizedBox(height: 24),

                        _buildSectionHeader('Security'),
                        _buildNumberField(
                          label: 'Session Timeout (minutes)',
                          initialValue: _editableSettings.sessionTimeoutMinutes,
                          onSaved: (value) =>
                          _editableSettings.sessionTimeoutMinutes =
                              int.parse(value!),
                        ),
                        const SizedBox(height: 40),

                        ElevatedButton.icon(
                          onPressed: _saveSettings,
                          icon: const Icon(Icons.save),
                          label: const Text('Save Settings'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 32, vertical: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Helper methods to build form fields ---

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        title,
        style: Theme
            .of(context)
            .textTheme
            .titleLarge
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildToggleField(
      {required String label, required bool value, required ValueChanged<
          bool> onChanged}) {
    return SwitchListTile(
      title: Text(label),
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: items.map((item) =>
          DropdownMenuItem(value: item, child: Text(item))).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildTextField({
    required String label,
    required String initialValue,
    required FormFieldSetter<String> onSaved,
  }) {
    return TextFormField(
      initialValue: initialValue,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) =>
      value!.isEmpty
          ? 'This field cannot be empty'
          : null,
      onSaved: onSaved,
    );
  }

  Widget _buildNumberField({
    required String label,
    required int initialValue,
    required FormFieldSetter<String> onSaved,
  }) {
    return TextFormField(
      initialValue: initialValue.toString(),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: (value) {
        if (value == null || value.isEmpty) return 'This field cannot be empty';
        if (int.tryParse(value) == null) return 'Please enter a valid number';
        return null;
      },
      onSaved: onSaved,
    );
  }
}
