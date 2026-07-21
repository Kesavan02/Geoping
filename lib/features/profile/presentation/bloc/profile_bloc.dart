import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/entities/user_profile.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final ProfileRepository profileRepository;

  ProfileBloc(this.profileRepository) : super(ProfileInitial()) {
    on<LoadProfile>(_onLoadProfile);
    on<UpdateProfile>(_onUpdateProfile);
    on<CreateInitialProfile>(_onCreateInitialProfile);
  }

  Future<void> _onLoadProfile(LoadProfile event, Emitter<ProfileState> emit) async {
    emit(ProfileLoading());
    try {
      final profile = await profileRepository.getUserProfile(event.uid);
      emit(ProfileLoaded(profile));
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> _onUpdateProfile(UpdateProfile event, Emitter<ProfileState> emit) async {
    emit(ProfileLoading());
    try {
      await profileRepository.updateUserProfile(event.profile);
      emit(ProfileLoaded(event.profile));
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> _onCreateInitialProfile(CreateInitialProfile event, Emitter<ProfileState> emit) async {
    try {
      final initialProfile = UserProfile(
        uid: event.uid,
        email: event.email,
        displayName: event.displayName ?? '',
        photoUrl: event.photoUrl ?? '',
      );
      await profileRepository.createUserProfile(initialProfile);
    } catch (e) {
      // Log error but maybe don't emit error state if this is background task
      debugPrint('Error creating initial profile: $e');
    }
  }
}
