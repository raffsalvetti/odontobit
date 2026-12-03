// lib/models/patient.dart
class Patient {
  final int id;
  final String name;
  final String phoneNumber;
  final String email;
  final DateTime lastVisit;
  final String status;

  Patient({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.email,
    required this.lastVisit,
    this.status = 'Active',
  });
}
