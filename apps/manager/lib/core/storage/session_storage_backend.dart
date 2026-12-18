import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/core/storage/session_storage_backend_stub.dart'
    if (dart.library.js_interop) 'package:odontobit/core/storage/session_storage_backend_web.dart'
    as platform_storage;

/// Armazenamento efêmero de sessão (chave-valor) sem acoplamento direto a `dart:html`.
abstract interface class KeyValueSessionStorage {
  String? read(String key);
  void write(String key, String value);
  void remove(String key);
  Iterable<String> keys();
  void clear();
}

/// Implementação em memória para testes VM e plataformas não-Web.
class InMemorySessionStorage implements KeyValueSessionStorage {
  final Map<String, String> _entries = <String, String>{};

  @override
  String? read(String key) => _entries[key];

  @override
  void write(String key, String value) {
    _entries[key] = value;
  }

  @override
  void remove(String key) {
    _entries.remove(key);
  }

  @override
  Iterable<String> keys() => List<String>.unmodifiable(_entries.keys);

  @override
  void clear() {
    _entries.clear();
  }
}

/// Cria o backend de armazenamento de sessão adequado à plataforma atual.
KeyValueSessionStorage createPlatformSessionStorage() =>
    platform_storage.createSessionStorage();

/// Provider do backend bruto de armazenamento de sessão.
final rawSessionStorageProvider = Provider<KeyValueSessionStorage>(
  (ref) => createPlatformSessionStorage(),
);
