import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/core/storage/session_storage_backend.dart';

/// Escopo composto de segregação de rascunhos locais por `(tenant_id, user_id)` (`RNF-DIS-002`).
@immutable
class DraftScope {
  const DraftScope({required this.tenantId, required this.userId});

  final String tenantId;
  final String userId;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DraftScope &&
            other.tenantId == tenantId &&
            other.userId == userId;
  }

  @override
  int get hashCode => Object.hash(tenantId, userId);
}

/// Contrato de armazenamento efêmero de rascunhos locais segregados por `(tenant_id, user_id)`.
abstract interface class SessionDraftStorage {
  void saveDraft({
    required DraftScope scope,
    required String draftKey,
    required String payload,
  });

  String? readDraft({required DraftScope scope, required String draftKey});

  void deleteDraft({required DraftScope scope, required String draftKey});

  void clearForScope(DraftScope scope);

  void clearAll();
}

/// Implementação segregada por `(tenant_id, user_id)` sobre `sessionStorage`.
class ScopedSessionDraftStorage implements SessionDraftStorage {
  const ScopedSessionDraftStorage(this._storage);

  static const String keyPrefix = 'odontobit.draft';

  final KeyValueSessionStorage _storage;

  KeyValueSessionStorage get storage => _storage;

  String _scopePrefix(DraftScope scope) =>
      '$keyPrefix:${Uri.encodeComponent(scope.tenantId)}:${Uri.encodeComponent(scope.userId)}:';

  String _buildKey(DraftScope scope, String draftKey) =>
      '${_scopePrefix(scope)}${Uri.encodeComponent(draftKey)}';

  @override
  void saveDraft({
    required DraftScope scope,
    required String draftKey,
    required String payload,
  }) {
    _storage.write(_buildKey(scope, draftKey), payload);
  }

  @override
  String? readDraft({required DraftScope scope, required String draftKey}) {
    return _storage.read(_buildKey(scope, draftKey));
  }

  @override
  void deleteDraft({required DraftScope scope, required String draftKey}) {
    _storage.remove(_buildKey(scope, draftKey));
  }

  @override
  void clearForScope(DraftScope scope) {
    final prefix = _scopePrefix(scope);
    final keysToRemove = _storage
        .keys()
        .where((key) => key.startsWith(prefix))
        .toList();
    for (final key in keysToRemove) {
      _storage.remove(key);
    }
  }

  @override
  void clearAll() {
    const prefix = '$keyPrefix:';
    final keysToRemove = _storage
        .keys()
        .where((key) => key.startsWith(prefix))
        .toList();
    for (final key in keysToRemove) {
      _storage.remove(key);
    }
  }
}

/// Provider global do armazenamento seguro de rascunhos locais.
final sessionDraftStorageProvider = Provider<SessionDraftStorage>(
  (ref) => ScopedSessionDraftStorage(ref.watch(rawSessionStorageProvider)),
);
