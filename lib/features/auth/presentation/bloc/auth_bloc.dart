import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../../profile/domain/repositories/profile_repository.dart';
import '../../../profile/domain/entities/user_profile.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class _UserChanged extends AuthEvent {
  final AppUser? user;
  const _UserChanged(this.user);
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;
  StreamSubscription<AppUser?>? _userSubscription;

  AuthBloc(this._authRepository, this._profileRepository)
    : super(AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<SignInWithEmailRequested>(_onSignInWithEmailRequested);
    on<SignUpWithEmailRequested>(_onSignUpWithEmailRequested);
    on<SignInWithGoogleRequested>(_onSignInWithGoogleRequested);
    on<SignOutRequested>(_onSignOutRequested);
    on<_UserChanged>(_onUserChanged);

    _userSubscription = _authRepository.user.listen((user) {
      add(_UserChanged(user));
    });
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    final user = await _authRepository.getCurrentUser();
    if (user != null) {
      emit(Authenticated(user));
    } else {
      emit(Unauthenticated());
    }
  }

  void _onUserChanged(_UserChanged event, Emitter<AuthState> emit) {
    if (event.user != null) {
      emit(Authenticated(event.user!));
    } else {
      emit(Unauthenticated());
    }
  }

  Future<void> _onSignInWithEmailRequested(
    SignInWithEmailRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.signInWithEmailAndPassword(
        event.email,
        event.password,
      );
      if (user != null) {
        emit(Authenticated(user));
      } else {
        emit(Unauthenticated());
      }
    } catch (e) {
      String errorMessage = e.toString();
      if (e is firebase.FirebaseAuthException && e.message != null) {
        errorMessage = e.message!;
      }
      emit(AuthFailure(errorMessage));
    }
  }

  Future<void> _onSignUpWithEmailRequested(
    SignUpWithEmailRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.signUpWithEmailAndPassword(
        event.email,
        event.password,
      );
      if (user != null) {
        // Create initial profile in Firestore
        try {
          await _profileRepository.createUserProfile(
            UserProfile(
              uid: user.uid,
              email: user.email ?? '',
              displayName: user.displayName ?? '',
              photoUrl: user.photoUrl ?? '',
            ),
          );
        } catch (profileError) {
          // Profile creation failure should not block sign up
        }
        emit(Authenticated(user));
      } else {
        emit(Unauthenticated());
      }
    } catch (e) {
      String errorMessage = e.toString();
      if (e is firebase.FirebaseAuthException && e.message != null) {
        errorMessage = e.message!;
      }
      emit(AuthFailure(errorMessage));
    }
  }

  Future<void> _onSignInWithGoogleRequested(
    SignInWithGoogleRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.signInWithGoogle();
      if (user != null) {
        try {
          // Check if profile exists, if not create it
          await _profileRepository.getUserProfile(user.uid);
        } catch (_) {
          try {
            await _profileRepository.createUserProfile(
              UserProfile(
                uid: user.uid,
                email: user.email ?? '',
                displayName: user.displayName ?? '',
                photoUrl: user.photoUrl ?? '',
              ),
            );
          } catch (profileError) {
            // Profile failure should not block user authentication
          }
        }
        emit(Authenticated(user));
      } else {
        emit(Unauthenticated());
      }
    } catch (e) {
      String errorMessage = e.toString();
      if (e is firebase.FirebaseAuthException && e.message != null) {
        errorMessage = e.message!;
      }
      emit(AuthFailure(errorMessage));
    }
  }

  Future<void> _onSignOutRequested(
    SignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _authRepository.signOut();
    } catch (e) {
      emit(AuthFailure(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _userSubscription?.cancel();
    return super.close();
  }
}
