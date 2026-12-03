class User {
  final int id;
  final String name;
  final String phoneNumber;
  final String email;
  final String status;

  User({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.email,
    this.status = 'Active',
  });
}
