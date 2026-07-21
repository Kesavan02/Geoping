import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_profile_model.dart';

class FirebaseProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'Users';

  Future<UserProfileModel> getUserProfile(String uid) async {
    final doc = await _firestore.collection(_collection).doc(uid).get();
    if (doc.exists) {
      return UserProfileModel.fromMap(doc.data()!, uid);
    } else {
      throw Exception('User profile not found');
    }
  }

  Future<void> updateUserProfile(UserProfileModel profile) async {
    await _firestore.collection(_collection).doc(profile.uid).update(profile.toMap());
  }

  Future<void> createUserProfile(UserProfileModel profile) async {
    await _firestore.collection(_collection).doc(profile.uid).set(profile.toMap());
  }
}
