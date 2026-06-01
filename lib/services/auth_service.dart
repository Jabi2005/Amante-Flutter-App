import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:uuid/uuid.dart';
import 'auth_local_db.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;

  AuthService._internal() {
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _isFirebaseLoggedIn = true;
        _controller.add(true);
        _autoSync();
      } else {
        _isFirebaseLoggedIn = false;
        _controller.add(_localUserId != null);
      }
    });
  }

  FirebaseAuth get _auth => FirebaseAuth.instanceFor(app: Firebase.app());
  final _controller = StreamController<bool>.broadcast();

  bool _isFirebaseLoggedIn = false;
  String? _localUserId;
  String? _localUserEmail;
  String? _localUserPassword;

  Stream<bool> get authStateChanges => _controller.stream;

  String? get currentUserId => _isFirebaseLoggedIn ? _auth.currentUser?.uid : _localUserId;
  String? get currentUserEmail => _isFirebaseLoggedIn ? _auth.currentUser?.email : _localUserEmail;

  bool _isOfflineException(FirebaseAuthException e) {
    return e.code == 'network-request-failed' || e.code == 'unavailable';
  }

  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      // Save locally to allow future offline logins on this device (Skip on Web)
      if (!kIsWeb) {
        final uid = _auth.currentUser!.uid;
        await AuthLocalDb.instance.saveUserLocally(uid, email, password, 1);
      }
    } on FirebaseAuthException catch (e) {
      if (!kIsWeb && _isOfflineException(e)) {
        // Offline fallback
        final user = await AuthLocalDb.instance.authenticateOffline(email, password);
        if (user != null) {
          _localUserId = user['id'];
          _localUserEmail = user['email'];
          _localUserPassword = password;
          _controller.add(true);
          return;
        }
      }
      rethrow;
    }
  }

  Future<void> signUp({required String email, required String password}) async {
    final offlineId = const Uuid().v4();
    
    // Always save to SQLite first (Skip on Web)
    if (!kIsWeb) {
      await AuthLocalDb.instance.saveUserLocally(offlineId, email, password, 0);
    }

    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      // Registration successful online! Update SQLite to synced
      if (!kIsWeb) {
        await AuthLocalDb.instance.saveUserLocally(cred.user!.uid, email, password, 1);
      }
    } on FirebaseAuthException catch (e) {
      if (!kIsWeb && _isOfflineException(e)) {
        // Offline fallback - proceed with the app locally!
        _localUserId = offlineId;
        _localUserEmail = email;
        _localUserPassword = password;
        _controller.add(true);
      } else {
        rethrow;
      }
    }
  }

  Future<void> signOut() async {
    _localUserId = null;
    _localUserEmail = null;
    _localUserPassword = null;
    await _auth.signOut();
    _controller.add(false);
  }

  /// Automatically pushes any pending local accounts to Firebase Authentication
  Future<void> _autoSync() async {
    if (kIsWeb) return;
    final pendingUsers = await AuthLocalDb.instance.getPendingUsers();
    
    for (var u in pendingUsers) {
      try {
        final email = u['email'] as String;
        // Note: we can't get the original password back from the hash, 
        // so automatic Firebase account creation from SQLite requires either 
        // storing the password in plaintext/reversible encryption locally,
        // or skipping auth sync for users who never provided it online.
        // For this hybrid project, we just keep them offline-only until they 
        // sign out and sign up again online, or we let them remain local.
        
        // As a workaround, if they are the currently active local user, we know their password.
        if (_localUserEmail == email && _localUserPassword != null) {
          final cred = await _auth.createUserWithEmailAndPassword(email: email, password: _localUserPassword!);
          await AuthLocalDb.instance.saveUserLocally(cred.user!.uid, email, _localUserPassword!, 1);
        }
      } catch (_) {}
    }
  }

  static String friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found': return 'No account found for that email.';
      case 'wrong-password':
      case 'invalid-credential': return 'Incorrect email or password.';
      case 'email-already-in-use': return 'An account already exists for that email.';
      case 'invalid-email': return 'Please enter a valid email address.';
      case 'weak-password': return 'Password must be at least 6 characters.';
      case 'too-many-requests': return 'Too many attempts. Please wait and try again.';
      default: return e.message ?? 'An unexpected error occurred.';
    }
  }
}
