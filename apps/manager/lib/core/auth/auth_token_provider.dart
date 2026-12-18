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
  Future<void> configureSessionPersistence() async {
    if (kIsWeb) {
      await _auth.setPersistence(Persistence.SESSION);
    }
  }

  @override
  Future<AuthTokenSnapshot?> getTokenSnapshot() async {
    final user = _auth.currentUser;
    if (user == null) {
      return null;
    }
    final result = await user.getIdTokenResult();
    final token = result.token;
    if (token == null || token.isEmpty) {
      return null;
    }
    final expiresAtUtc =
        result.expirationTime?.toUtc() ??
        DateTime.now().toUtc().add(const Duration(minutes: 55));
    return AuthTokenSnapshot(token: token, expiresAtUtc: expiresAtUtc);
  }

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async {
    final user = _auth.currentUser;
    if (user == null) {
      return null;
    }
    return user.getIdToken(forceRefresh);
  }

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    await configureSessionPersistence();
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }
}

/// Provider global de autenticação injetável para testes e produção.
final authTokenProvider = Provider<AuthTokenProvider>(
  (ref) => FirebaseAuthTokenProvider(),
);
