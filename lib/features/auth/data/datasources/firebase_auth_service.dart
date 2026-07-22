import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart' as g_sign;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class FirebaseAuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final g_sign.GoogleSignIn _googleSignIn = g_sign.GoogleSignIn.instance;
  bool _isGoogleSignInInitialized = false;

  FirebaseAuthService() {
    _initGoogleSignIn();
  }

  Future<void> _initGoogleSignIn() async {
    if (_isGoogleSignInInitialized) return;
    String? serverClientId;
    try {
      serverClientId = dotenv.env['GOOGLE_SERVER_CLIENT_ID'];
    } catch (e) {
      debugPrint("Error reading GOOGLE_SERVER_CLIENT_ID from dotenv: $e");
    }

    try {
      await _googleSignIn.initialize(
        serverClientId: serverClientId,
      );
      _isGoogleSignInInitialized = true;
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
    try {
      await _initGoogleSignIn();
      final g_sign.GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
      final g_sign.GoogleSignInAuthentication googleAuth = googleUser.authentication;
      
      final String? idToken = googleAuth.idToken;
      if (idToken == null) {
        throw FirebaseAuthException(
          code: 'null-id-token',
          message: 'Google Sign-In failed to obtain an ID token.',
        );
      }

      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: idToken,
      );

      return await _firebaseAuth.signInWithCredential(credential);
    } on g_sign.GoogleSignInException catch (e) {
      if (e.code == g_sign.GoogleSignInExceptionCode.canceled) {
        debugPrint("Google Sign-In canceled by the user.");
        return null;
      }
      debugPrint("Error during Google Sign-In: $e");
      rethrow;
    } on FirebaseAuthException catch (e) {
      debugPrint("Firebase Auth Exception during Google Sign-In: [${e.code}] ${e.message}");
      if (e.code == 'account-exists-with-different-credential') {
        throw FirebaseAuthException(
          code: e.code,
          message: 'An account already exists with this email address using Email & Password. Please sign in with your email and password above.',
        );
      }
      rethrow;
    } catch (e) {
      debugPrint("Error during Google Sign-In: $e");
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
  }
}
