import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../utils/id_gen.dart';
import '../local/local_store.dart';

@immutable
class AuthUser {
  const AuthUser({
    required this.uid,
    this.displayName = '',
    this.email = '',
    this.isAnonymous = true,
  });

  final String uid;
  final String displayName;
  final String email;
  final bool isAnonymous;
}

/// ---------------------------------------------------------------------------
/// Authentication boundary.
///
/// The app only needs a stable uid to namespace data. [LocalAuthService]
/// provides one without any backend, so the whole product works signed-out.
///
/// TODO(production): add `firebase_auth` and implement FirebaseAuthService:
///
///   class FirebaseAuthService implements AuthService {
///     final FirebaseAuth _auth = FirebaseAuth.instance;
///
///     @override
///     Stream<AuthUser?> get changes => _auth.authStateChanges().map(_map);
///
///     @override
///     Future<AuthUser> signInAnonymously() async =>
///         _map((await _auth.signInAnonymously()).user)!;
///
///     @override
///     Future<String?> idToken() => _auth.currentUser?.getIdToken();
///     …
///   }
///
/// Then swap the instance in ServiceBundle.create(). Nothing in the feature
/// layer changes.
/// ---------------------------------------------------------------------------
abstract class AuthService {
  AuthUser? get currentUser;

  Stream<AuthUser?> get changes;

  Future<AuthUser> signInAnonymously();

  Future<AuthUser> signInWithEmail(String email, String password);

  Future<void> signOut();

  /// Bearer token forwarded to the AI backend. Null when signed out.
  Future<String?> idToken();
}

/// Offline-first implementation: mints a device-local uid and persists it.
class LocalAuthService implements AuthService {
  LocalAuthService(this._store);

  static const String _uidKey = 'sf.auth.uid';
  static const String _nameKey = 'sf.auth.name';
  static const String _emailKey = 'sf.auth.email';

  final LocalStore _store;
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();

  AuthUser? _current;

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> get changes => _controller.stream;

  /// Restores (or creates) the device identity. Called once at startup.
  Future<AuthUser> restore() async {
    final String uid = _store.getString(_uidKey) ?? IdGen.next('u');
    await _store.setString(_uidKey, uid);
    _current = AuthUser(
      uid: uid,
      displayName: _store.getString(_nameKey) ?? '',
      email: _store.getString(_emailKey) ?? '',
      isAnonymous: (_store.getString(_emailKey) ?? '').isEmpty,
    );
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<AuthUser> signInAnonymously() => restore();

  @override
  Future<AuthUser> signInWithEmail(String email, String password) async {
    // Local mode does not verify credentials — it only labels the device
    // identity. Real verification arrives with FirebaseAuthService.
    final AuthUser base = _current ?? await restore();
    await _store.setString(_emailKey, email);
    _current = AuthUser(
      uid: base.uid,
      displayName: base.displayName,
      email: email,
      isAnonymous: false,
    );
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<void> signOut() async {
    await _store.remove(_emailKey);
    _current = _current == null
        ? null
        : AuthUser(uid: _current!.uid, isAnonymous: true);
    _controller.add(_current);
  }

  @override
  Future<String?> idToken() async => null;

  void dispose() => _controller.close();
}
