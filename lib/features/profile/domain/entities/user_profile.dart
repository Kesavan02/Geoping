import 'saved_place.dart';

class UserProfile {
  final String uid;
  final String email;
  final String displayName;
  final String photoUrl;
  final String phoneNumber;
  final String bio;
  final List<SavedPlace> savedPlaces;

  const UserProfile({
    required this.uid,
    required this.email,
    this.displayName = '',
    this.photoUrl = '',
    this.phoneNumber = '',
    this.bio = '',
    this.savedPlaces = const [],
  });

  UserProfile copyWith({
    String? displayName,
    String? photoUrl,
    String? phoneNumber,
    String? bio,
    List<SavedPlace>? savedPlaces,
  }) {
    return UserProfile(
      uid: uid,
      email: email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      bio: bio ?? this.bio,
      savedPlaces: savedPlaces ?? this.savedPlaces,
    );
  }
}
