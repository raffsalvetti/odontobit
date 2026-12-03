import 'package:odontobit/models/patient.dart';
import 'package:odontobit/services/patient_crud_service.dart';

class MockPatientService implements PatientService {

  final List<Patient> _patients = [
    Patient(id: 1, name: 'Raffaello Nelson', phoneNumber: '(11) 98765-4321', email: 'raffaello@email.com', lastVisit: DateTime(2025, 10, 20)),
    Patient(id: 2, name: 'Jane Doe', phoneNumber: '(22) 12345-6789', email: 'jane.d@email.com', lastVisit: DateTime(2025, 10, 15), status: 'Inactive'),
    Patient(id: 3, name: 'John Smith', phoneNumber: '(33) 55555-8888', email: 'john.smith@email.com', lastVisit: DateTime(2025, 9, 30)),
    Patient(id: 4, name: 'Maria Garcia', phoneNumber: '(44) 99999-1111', email: 'maria.g@email.com', lastVisit: DateTime(2025, 10, 22)),
    Patient(id: 5, name: 'Carlos Oliveira', phoneNumber: '(55) 88888-2222', email: 'carlos.o@email.com', lastVisit: DateTime(2025, 8, 5)),
    Patient(id: 6, name: 'Beatriz Souza', phoneNumber: '(66) 11111-3333', email: 'bia@email.com', lastVisit: DateTime(2025, 11, 1)),
    Patient(id: 7, name: 'Lucas Ferreira', phoneNumber: '(77) 22222-4444', email: 'lucas@email.com', lastVisit: DateTime(2025, 11, 2)),
    Patient(id: 8, name: 'Julia Martins', phoneNumber: '(88) 33333-5555', email: 'julia@email.com', lastVisit: DateTime(2025, 11, 3)),
    Patient(id: 9, name: 'Pedro Alves', phoneNumber: '(99) 44444-6666', email: 'pedro@email.com', lastVisit: DateTime(2025, 11, 4)),
    Patient(id: 10, name: 'Fernanda Lima', phoneNumber: '(10) 55555-7777', email: 'fe.lima@email.com', lastVisit: DateTime(2025, 11, 5)),
    Patient(id: 11, name: 'Ricardo Pereira', phoneNumber: '(12) 66666-8888', email: 'ricardo@email.com', lastVisit: DateTime(2025, 11, 6)),
  ];

  final _delay = const Duration(milliseconds: 400);

  @override
  Future<Patient> addModel(Patient model) async {
    await Future.delayed(_delay);
    final newPatient = Patient(
      id: DateTime.now().millisecondsSinceEpoch,
      name: model.name,
      phoneNumber: model.phoneNumber,
      email: model.email,
      lastVisit: model.lastVisit,
      status: model.status,
    );
    _patients.add(newPatient);
    return newPatient;
  }

  @override
  Future<void> deleteModel(int modelId) async {
    await Future.delayed(_delay);
    _patients.removeWhere((p) => p.id == modelId);
  }

  @override
  Future<List<Patient>> getModels({String? searchQuery}) async {
    await Future.delayed(_delay);
    if (searchQuery == null || searchQuery.isEmpty) {
      return List.from(_patients);
    }
    final query = searchQuery.toLowerCase();
    return _patients.where((patient) {
      return patient.name.toLowerCase().contains(query) ||
          patient.email.toLowerCase().contains(query) ||
          patient.phoneNumber.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Future<Patient> updateModel(Patient model) async {
    await Future.delayed(_delay);
    final index = _patients.indexWhere((p) => p.id == model.id);
    if (index != -1) {
      _patients[index] = model;
      return model;
    }
    throw Exception('Patient not found');
  }
}
