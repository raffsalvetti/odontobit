import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Snapshot de ID Token com instante de expiração UTC para renovação proativa no interceptor.
@immutable
class AuthTokenSnapshot {
  const AuthTokenSnapshot({required this.token, required this.expiresAtUtc});

  final String token;
  final DateTime expiresAtUtc;
}

/// Abstração injetável de autenticação no Identity Platform / Firebase Auth (`ADR-0003`, `ADR-0006`).
abstract interface class AuthTokenProvider {
  String? get currentUserEmail;

  /// Configura persistência de sessão (`Persistence.SESSION` na Web) antes do uso.
  Future<void> configureSessionPersistence();

  /// Retorna o token atual e sua expiração UTC, ou `null` quando não autenticado.
  Future<AuthTokenSnapshot?> getTokenSnapshot();

  /// Obtém o ID Token atual, renovando no IdP quando [forceRefresh] é `true`.
  Future<String?> getIdToken({bool forceRefresh = false});

  /// Autentica ou reautentica o usuário no IdP com e-mail e senha.
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Encerra a sessão local no SDK do IdP.
  Future<void> signOut();
}

/// Implementação de [AuthTokenProvider] baseada em `firebase_auth`.
class FirebaseAuthTokenProvider implements AuthTokenProvider {
  FirebaseAuthTokenProvider({FirebaseAuth? firebaseAuth})
    : _firebaseAuth = firebaseAuth;

  final FirebaseAuth? _firebaseAuth;

  FirebaseAuth get _auth => _firebaseAuth ?? FirebaseAuth.instance;

  @override
  String? get currentUserEmail => _auth.currentUser?.email;

  @override
  Future<void> configureSessionPersistence() {
    throw UnimplementedError(
      'FirebaseAuthTokenProvider.configureSessionPersistence',
    );
  }

  @override
  Future<AuthTokenSnapshot?> getTokenSnapshot() {
    throw UnimplementedError('FirebaseAuthTokenProvider.getTokenSnapshot');
  }

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) {
    throw UnimplementedError('FirebaseAuthTokenProvider.getIdToken');
  }

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    throw UnimplementedError(
      'FirebaseAuthTokenProvider.signInWithEmailAndPassword',
    );
  }

  @override
  Future<void> signOut() {
    throw UnimplementedError('FirebaseAuthTokenProvider.signOut');
  }
}

/// Provider global de autenticação injetável para testes e produção.
final authTokenProvider = Provider<AuthTokenProvider>(
  (ref) => FirebaseAuthTokenProvider(),
);
