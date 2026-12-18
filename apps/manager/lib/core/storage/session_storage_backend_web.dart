import 'package:odontobit/core/storage/session_storage_backend.dart';
import 'package:web/web.dart' as web;

/// Adaptador Web usando `package:web` (`window.sessionStorage`), sem `dart:html`.
class WebSessionStorageBackend implements KeyValueSessionStorage {
  @override
  String? read(String key) => web.window.sessionStorage.getItem(key);

  @override
  void write(String key, String value) {
    web.window.sessionStorage.setItem(key, value);
  }

  @override
  void remove(String key) {
    web.window.sessionStorage.removeItem(key);
  }

  @override
  Iterable<String> keys() {
    final storage = web.window.sessionStorage;
    final result = <String>[];
    for (var i = 0; i < storage.length; i++) {
      final key = storage.key(i);
      if (key != null) {
        result.add(key);
      }
    }
    return result;
  }

  @override
  void clear() {
    web.window.sessionStorage.clear();
  }
}

/// Fábrica Web para armazenamento efêmero em `sessionStorage`.
KeyValueSessionStorage createSessionStorage() => WebSessionStorageBackend();
