import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/firebase_profile_service.dart';
import '../models/user_profile_model.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final FirebaseProfileService _profileService;

  ProfileRepositoryImpl(this._profileService);

  @override
  Future<UserProfile> getUserProfile(String uid) async {
    return await _profileService.getUserProfile(uid);
  }

  @override
  Future<void> updateUserProfile(UserProfile profile) async {
    await _profileService.updateUserProfile(UserProfileModel.fromEntity(profile));
  }

  @override
  Future<void> createUserProfile(UserProfile profile) async {
    await _profileService.createUserProfile(UserProfileModel.fromEntity(profile));
  }
}
