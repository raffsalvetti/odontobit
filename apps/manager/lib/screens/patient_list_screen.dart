// lib/screens/patient_list_screen.dart
import 'package:flutter/material.dart';
import 'package:odontobit/models/patient.dart';
import 'package:odontobit/screens/patient_profile_screen.dart';
import 'package:odontobit/services/patient_service.dart';

import '../services/patient_crud_service.dart';

class PatientListScreen extends StatefulWidget {
  const PatientListScreen({super.key});

  @override
  State<PatientListScreen> createState() => _PatientListScreenState();
}

// +++ 1. CREATE THE DATATABLESOURCE +++
/// Data source for the paginated table.
/// This class tells the table how to fetch rows and what data to display.
class _PatientDataSource extends DataTableSource {
  final List<Patient> _patients;
  final void Function(Patient) _onEdit;
  final void Function(Patient) _onDelete;

  _PatientDataSource(this._patients, this._onEdit, this._onDelete);

  @override
  DataRow? getRow(int index) {
    if (index >= _patients.length) {
      return null;
    }
    final patient = _patients[index];
    return DataRow(
      cells: [
        DataCell(Text(patient.name)),
        DataCell(Text(patient.phoneNumber)),
        DataCell(Text(patient.email)),
        DataCell(Text(
            '${patient.lastVisit.day}/${patient.lastVisit.month}/${patient.lastVisit.year}')),
        DataCell(
          Chip(
            label: Text(patient.status),
            backgroundColor: patient.status == 'Active'
                ? Colors.green.shade100
                : Colors.grey.shade300,
            labelStyle: TextStyle(
                color: patient.status == 'Active'
                    ? Colors.green.shade800
                    : Colors.grey.shade800),
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
          ),
        ),
        DataCell(
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: () => _onEdit(patient),
                tooltip: 'Edit',
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _onDelete(patient),
                tooltip: 'Delete',
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => _patients.length;

  @override
  int get selectedRowCount => 0; // We are not using row selection.
}

class _PatientListScreenState extends State<PatientListScreen> {
  final PatientService _patientService = MockPatientService(); // Inject the service
  final TextEditingController _searchController = TextEditingController();
  late Future<List<Patient>> _patientsFuture; // Future to drive the FutureBuilder
  String _searchQuery = '';

  int _rowsPerPage = PaginatedDataTable.defaultRowsPerPage;
  static const double _desktopBreakpoint = 768.0;


  @override
  void initState() {
    super.initState();
    // Fetch initial data
    _patientsFuture = _patientService.getModels();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    // Only trigger a new fetch if the query has actually changed
    if (_searchController.text != _searchQuery) {
      setState(() {
        _searchQuery = _searchController.text;
        _patientsFuture = _patientService.getModels(searchQuery: _searchQuery);
      });
    }
  }

  // This function now just re-triggers the future
  void _refreshData() {
    setState(() {
      _patientsFuture = _patientService.getModels(searchQuery: _searchQuery);
    });
  }

  Future<void> _showPatientProfile({Patient? patient}) async {
    final result = await showDialog<Patient>(
      context: context,
      builder: (context) => Dialog(
        child: SizedBox(width: 800, height: 650, child: PatientProfileScreen(patient: patient)),
      ),
    );

    if (result != null) {
      // Instead of modifying a local list, we call the service
      if (patient == null) {
        await _patientService.addModel(result);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${result.name} added successfully!')));
      } else {
        await _patientService.updateModel(result);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${result.name} updated successfully!')));
      }
      _refreshData(); // Refresh the list from the "database"
    }
  }

  void _addPatient() => _showPatientProfile();
  void _editPatient(Patient patient) => _showPatientProfile(patient: patient);

  void _deletePatient(Patient patient) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Deletion'),
          content: Text('Are you sure you want to delete ${patient.name}?'),
          actions: <Widget>[
            TextButton(child: const Text('Cancel'), onPressed: () => Navigator.of(context).pop()),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
              onPressed: () async {
                Navigator.of(context).pop();
                await _patientService.deleteModel(patient.id);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${patient.name} deleted')));
                _refreshData(); // Refresh the list
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          Expanded(
            child: FutureBuilder<List<Patient>>(
              future: _patientsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No patients found.'));
                }

                final patients = snapshot.data!;
                final patientDataSource = _PatientDataSource(patients, _editPatient, _deletePatient);

                return LayoutBuilder(builder: (context, constraints) {
                  // Dynamic row calculation logic remains the same
                  const double headerHeight = 56.0, footerHeight = 56.0, rowHeight = 52.0;
                  final availableHeight = constraints.maxHeight - headerHeight - footerHeight;
                  final maxRows = (availableHeight / rowHeight).floor();
                  final dynamicRowsPerPage = maxRows > 0 ? maxRows : 1;

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (_rowsPerPage != dynamicRowsPerPage) {
                      setState(() => _rowsPerPage = dynamicRowsPerPage);
                    }
                  });

                  return PaginatedDataTable(
                    header: const Text('Patient Records'),
                    rowsPerPage: _rowsPerPage,
                    onRowsPerPageChanged: null,
                    source: patientDataSource,
                    columns: _buildTableColumns(),
                    columnSpacing: 100,
                    horizontalMargin: 40,
                  );
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Title
        Text(
          'Patients',
          style: Theme
              .of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        // Actions
        Row(
          children: [
            SizedBox(
              width: 250,
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  labelText: 'Search Patients',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton.icon(
              onPressed: _addPatient,
              icon: const Icon(Icons.add),
              label: const Text('Add Patient'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<DataColumn> _buildTableColumns() {
    return const [
      DataColumn(label: Text('Name')),
      DataColumn(label: Text('Phone Number')),
      DataColumn(label: Text('Email')),
      DataColumn(label: Text('Last Visit')),
      DataColumn(label: Text('Status')),
      DataColumn(label: Text('Actions')),
    ];
  }
}
