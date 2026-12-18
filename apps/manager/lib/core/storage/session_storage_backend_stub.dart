import 'package:odontobit/core/storage/session_storage_backend.dart';

/// Fallback não-Web (VM/Desktop/Mobile) para armazenamento efêmero de sessão.
KeyValueSessionStorage createSessionStorage() => InMemorySessionStorage();
