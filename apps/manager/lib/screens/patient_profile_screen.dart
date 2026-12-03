// lib/screens/patient_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:odontobit/models/patient.dart';

class PatientProfileScreen extends StatefulWidget {
  final Patient? patient; // Make patient optional

  const PatientProfileScreen({super.key, this.patient});

  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late String _status;
  late bool _isEditMode;

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.patient != null;

    // Initialize controllers with patient data if in edit mode, otherwise empty
    _nameController =
        TextEditingController(text: _isEditMode ? widget.patient!.name : '');
    _phoneController = TextEditingController(
        text: _isEditMode ? widget.patient!.phoneNumber : '');
    _emailController =
        TextEditingController(text: _isEditMode ? widget.patient!.email : '');
    _status = _isEditMode ? widget.patient!.status : 'Active';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _savePatient() {
    if (_formKey.currentState!.validate()) {
      // Create a new Patient object from the form data
      final newPatientData = Patient(
        id: _isEditMode ? widget.patient!.id : DateTime
            .now()
            .millisecondsSinceEpoch,
        // Use existing or generate new ID
        name: _nameController.text,
        phoneNumber: _phoneController.text,
        email: _emailController.text,
        status: _status,
        lastVisit: _isEditMode ? widget.patient!.lastVisit : DateTime.now(),
      );

      // --- TODO: IMPLEMENT YOUR DATABASE/API LOGIC HERE ---
      // If _isEditMode, update the existing patient.
      // If not, add the new patient to your data source.

      // Pop the screen and return the new/updated patient data
      Navigator.of(context).pop(newPatientData);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Patient' : 'Add New Patient'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Center(
        child: Container(
          // Constrain width for better readability on large screens
          constraints: const BoxConstraints(maxWidth: 800),
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildProfileHeader(),
                  const SizedBox(height: 32),
                  _buildTextFormField(
                    controller: _nameController,
                    label: 'Full Name',
                    icon: Icons.person_outline,
                    validator: (value) =>
                    value!.isEmpty
                        ? 'Name cannot be empty'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  _buildTextFormField(
                    controller: _phoneController,
                    label: 'Phone Number',
                    icon: Icons.phone_outlined,
                    validator: (value) =>
                    value!.isEmpty
                        ? 'Phone number cannot be empty'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  _buildTextFormField(
                    controller: _emailController,
                    label: 'Email Address',
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value!.isEmpty) return 'Email cannot be empty';
                      if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value)) {
                        return 'Please enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  _buildStatusDropdown(),
                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: _savePatient,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      _isEditMode ? 'SAVE CHANGES' : 'ADD PATIENT',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    // A simple header with a placeholder avatar
    return Row(
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: Colors.grey.shade300,
          child: Icon(Icons.person, size: 50, color: Colors.grey.shade600),
        ),
        const SizedBox(width: 20),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEditMode ? widget.patient!.name : 'New Patient',
              style: Theme
                  .of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (_isEditMode)
              Text(
                'ID: ${widget.patient!.id}',
                style: Theme
                    .of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Colors.grey),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildTextFormField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12))),
      ),
      validator: validator,
    );
  }

  Widget _buildStatusDropdown() {
    return DropdownButtonFormField<String>(
      value: _status,
      decoration: const InputDecoration(
        labelText: 'Status',
        prefixIcon: Icon(Icons.toggle_on_outlined),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12))),
      ),
      items: ['Active', 'Inactive'].map((String value) {
        return DropdownMenuItem<String>(
          value: value,
          child: Text(value),
        );
      }).toList(),
      onChanged: (newValue) {
        if (newValue != null) {
          setState(() {
            _status = newValue;
          });
        }
      },
    );
  }
}
