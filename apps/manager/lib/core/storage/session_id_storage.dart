import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/core/storage/session_storage_backend.dart';

/// Contrato de persistência efêmera de `X-Session-Id` na aba atual (`ADR-0006`).
abstract interface class SessionIdStorage {
  String? readSessionId();
  void writeSessionId(String sessionId);
  void clearSessionId();
}

/// Implementação de [SessionIdStorage] sobre [KeyValueSessionStorage] (`sessionStorage`).
class BrowserSessionIdStorage implements SessionIdStorage {
  const BrowserSessionIdStorage(this._storage);

  static const String storageKey = 'odontobit.session_id';

  final KeyValueSessionStorage _storage;

  @override
  String? readSessionId() {
    throw UnimplementedError('BrowserSessionIdStorage.readSessionId');
  }

  @override
  void writeSessionId(String sessionId) {
    throw UnimplementedError('BrowserSessionIdStorage.writeSessionId');
  }

  @override
  void clearSessionId() {
    throw UnimplementedError('BrowserSessionIdStorage.clearSessionId');
  }

  // Referência explícita para evitar lint de campo não utilizado no stub Red.
  KeyValueSessionStorage get storage => _storage;
}

/// Provider global de persistência efêmera de `X-Session-Id`.
final sessionIdStorageProvider = Provider<SessionIdStorage>(
  (ref) => BrowserSessionIdStorage(ref.watch(rawSessionStorageProvider)),
);
