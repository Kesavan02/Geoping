import '../../domain/entities/user_profile.dart';

abstract class ProfileEvent {}

class LoadProfile extends ProfileEvent {
  final String uid;
  LoadProfile(this.uid);
}

class UpdateProfile extends ProfileEvent {
  final UserProfile profile;
  UpdateProfile(this.profile);
}

class CreateInitialProfile extends ProfileEvent {
  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;

  CreateInitialProfile({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
  });
}
