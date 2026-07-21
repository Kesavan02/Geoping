import 'package:firebase_auth/firebase_auth.dart' as firebase;
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/firebase_auth_service.dart';

class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuthService _firebaseAuthService;

  AuthRepositoryImpl(this._firebaseAuthService);

  AppUser? _mapFirebaseUser(firebase.User? user) {
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }

  @override
  Stream<AppUser?> get user {
    return _firebaseAuthService.authStateChanges.map(_mapFirebaseUser);
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    final user = _firebaseAuthService.currentUser;
    return _mapFirebaseUser(user);
  }

  @override
  Future<AppUser?> signInWithEmailAndPassword(String email, String password) async {
    final credential = await _firebaseAuthService.signInWithEmailAndPassword(email, password);
    return _mapFirebaseUser(credential.user);
  }

  @override
  Future<AppUser?> signUpWithEmailAndPassword(String email, String password) async {
    final credential = await _firebaseAuthService.signUpWithEmailAndPassword(email, password);
    return _mapFirebaseUser(credential.user);
  }

  @override
  Future<AppUser?> signInWithGoogle() async {
    final credential = await _firebaseAuthService.signInWithGoogle();
    if (credential == null) return null;
    return _mapFirebaseUser(credential.user);
  }

  @override
  Future<void> signOut() async {
    await _firebaseAuthService.signOut();
  }
}
