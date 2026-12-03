import 'package:odontobit/models/user.dart';
import 'package:odontobit/services/generic_crud_service.dart';

abstract class UserService extends GenericCrudService<User> {

}

class MockUserService implements UserService {
  final List<User> _users = [
    User(id: 1, name: 'Raffaello', phoneNumber: '(11) 98765-4321', email: 'raffaello@email.com'),
    User(id: 2, name: 'Jane Doe', phoneNumber: '(22) 12345-6789', email: 'jane.d@email.com', status: 'Inactive'),
    User(id: 3, name: 'John Smith', phoneNumber: '(33) 55555-8888', email: 'john.smith@email.com'),
    User(id: 4, name: 'Maria Garcia', phoneNumber: '(44) 99999-1111', email: 'maria.g@email.com'),
    User(id: 5, name: 'Carlos Oliveira', phoneNumber: '(55) 88888-2222', email: 'carlos.o@email.com'),
    User(id: 6, name: 'Beatriz Souza', phoneNumber: '(66) 11111-3333', email: 'bia@email.com'),
    User(id: 7, name: 'Jane Doe', phoneNumber: '(22) 12345-6789', email: 'jane.d@email.com', status: 'Inactive'),
    User(id: 8, name: 'John Smith', phoneNumber: '(33) 55555-8888', email: 'john.smith@email.com'),
    User(id: 9, name: 'Maria Garcia', phoneNumber: '(44) 99999-1111', email: 'maria.g@email.com'),
    User(id: 10, name: 'Carlos Oliveira', phoneNumber: '(55) 88888-2222', email: 'carlos.o@email.com'),
    User(id: 11, name: 'Beatriz Souza', phoneNumber: '(66) 11111-3333', email: 'bia@email.com'),
    User(id: 12, name: 'Jane Doe', phoneNumber: '(22) 12345-6789', email: 'jane.d@email.com', status: 'Inactive'),
    User(id: 13, name: 'John Smith', phoneNumber: '(33) 55555-8888', email: 'john.smith@email.com'),
    User(id: 14, name: 'Maria Garcia', phoneNumber: '(44) 99999-1111', email: 'maria.g@email.com'),
    User(id: 15, name: 'Carlos Oliveira', phoneNumber: '(55) 88888-2222', email: 'carlos.o@email.com'),
    User(id: 16, name: 'Beatriz Souza', phoneNumber: '(66) 11111-3333', email: 'bia@email.com'),
  ];

  final _delay = const Duration(milliseconds: 400);

  @override
  Future<User> addModel(User model) async {
    await Future.delayed(_delay);
    final newUser = User(
      id: DateTime.now().millisecondsSinceEpoch,
      name: model.name,
      phoneNumber: model.phoneNumber,
      email: model.email,
      status: model.status,
    );
    _users.add(newUser);
    return newUser;
  }

  @override
  Future<void> deleteModel(int modelId) async {
    await Future.delayed(_delay);
    _users.removeWhere((p) => p.id == modelId);
  }

  @override
  Future<List<User>> getModels({String? searchQuery}) async {
    await Future.delayed(_delay);
    if (searchQuery == null || searchQuery.isEmpty) {
      return List.from(_users);
    }
    final query = searchQuery.toLowerCase();
    return _users.where((user) {
      return user.name.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query) ||
          user.phoneNumber.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Future<User> updateModel(User model) async {
    await Future.delayed(_delay);
    final index = _users.indexWhere((p) => p.id == model.id);
    if (index != -1) {
      _users[index] = model;
      return model;
    }
    throw Exception('User not found');
  }
  
}