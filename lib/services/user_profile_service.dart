// lib/services/user_profile_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:logistics_supply_app/models/user_profile.dart';

class UserProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collectionName = 'user_profiles';

  // Create user profile
  Future<void> createUserProfile(UserProfile profile) async {
    try {
      await _firestore.collection(_collectionName).doc(profile.uid).set(profile.toMap());
      print('UserProfileService: Created profile for ${profile.uid}');
    } catch (e) {
      print('Error creating user profile: $e');
      rethrow;
    }
  }

  // Get user profile
  Future<UserProfile?> getUserProfile(String uid) async {
    try {
      final doc = await _firestore.collection(_collectionName).doc(uid).get();
      if (doc.exists) {
        return UserProfile.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Error getting user profile: $e');
      return null;
    }
  }

  // Get user profile stream
  Stream<UserProfile?> getUserProfileStream(String uid) {
    return _firestore
        .collection(_collectionName)
        .doc(uid)
        .snapshots()
        .map((snapshot) {
      if (snapshot.exists) {
        return UserProfile.fromMap(snapshot.data()!);
      }
      return null;
    });
  }

  // Update user profile (creates if doesn't exist)
  Future<void> updateUserProfile(String uid, {String? displayName, String? photoUrl, String? email}) async {
    try {
      // Check if profile exists
      final doc = await _firestore.collection(_collectionName).doc(uid).get();
      
      if (!doc.exists) {
        // Create new profile if it doesn't exist
        final profile = UserProfile(
          uid: uid,
          email: email ?? '',
          displayName: displayName ?? email?.split('@')[0] ?? 'User',
          photoUrl: photoUrl,
          createdAt: DateTime.now(),
        );
        await _firestore.collection(_collectionName).doc(uid).set(profile.toMap());
        print('UserProfileService: Created new profile for $uid');
      } else {
        // Update existing profile
        final Map<String, dynamic> updates = {
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        };
        
        if (displayName != null) {
          updates['displayName'] = displayName;
        }
        
        if (photoUrl != null) {
          updates['photoUrl'] = photoUrl;
        }

        await _firestore.collection(_collectionName).doc(uid).update(updates);
        print('UserProfileService: Updated profile for $uid');
      }
    } catch (e) {
      print('Error updating user profile: $e');
      rethrow;
    }
  }

  // Delete user profile
  Future<void> deleteUserProfile(String uid) async {
    try {
      await _firestore.collection(_collectionName).doc(uid).delete();
      print('UserProfileService: Deleted profile for $uid');
    } catch (e) {
      print('Error deleting user profile: $e');
      rethrow;
    }
  }
}
