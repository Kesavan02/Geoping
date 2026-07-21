import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart' as g_sign;

class FirebaseAuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final g_sign.GoogleSignIn _googleSignIn = g_sign.GoogleSignIn.instance;

  FirebaseAuthService() {
    _initGoogleSignIn();
  }

  Future<void> _initGoogleSignIn() async {
    String? serverClientId;
    try {
      final envContent = await rootBundle.loadString('API/.env');
      final lines = envContent.split('\n');
      for (var line in lines) {
        final parts = line.split('=');
        if (parts.length >= 2 && parts[0].trim() == 'GOOGLE_SERVER_CLIENT_ID') {
          serverClientId = parts[1].trim().replaceAll('"', '').replaceAll("'", '');
          break;
        }
      }
    } catch (e) {
      debugPrint("Error loading .env file in FirebaseAuthService: $e");
    }

    try {
      await _googleSignIn.initialize(
        serverClientId: serverClientId,
      );
    } catch (error) {
      debugPrint("Error initializing Google Sign-In: $error");
    }
  }

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  User? get currentUser => _firebaseAuth.currentUser;

  Future<UserCredential> signInWithEmailAndPassword(String email, String password) async {
    return await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<UserCredential> signUpWithEmailAndPassword(String email, String password) async {
    return await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<UserCredential?> signInWithGoogle() async {
    // In google_sign_in 7.x, authenticate is used instead of signIn
    final g_sign.GoogleSignInAccount googleUser = await _googleSignIn.authenticate();

    // In google_sign_in 7.x, authentication is a direct getter (no await)
    final g_sign.GoogleSignInAuthentication googleAuth = googleUser.authentication;
    
    // Only idToken is required for Firebase Google Auth, accessToken is optional
    final AuthCredential credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );

    return await _firebaseAuth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
  }
}
