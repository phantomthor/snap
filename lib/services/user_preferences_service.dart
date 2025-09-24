import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';

class UserPreferencesService {
  static const String _userDataKey = 'user_data';
  static const String _isLoggedInKey = 'is_logged_in';

  /// Save user login information to shared preferences
  static Future<void> saveUserData(User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final userData = {
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName,
        'photoURL': user.photoURL,
        'phoneNumber': user.phoneNumber,
        'emailVerified': user.emailVerified,
        'isAnonymous': user.isAnonymous,
        'metadata': {
          'creationTime': user.metadata.creationTime?.millisecondsSinceEpoch,
          'lastSignInTime': user.metadata.lastSignInTime?.millisecondsSinceEpoch,
        },
        'providerData': user.providerData.map((provider) => {
          'providerId': provider.providerId,
          'uid': provider.uid,
          'displayName': provider.displayName,
          'email': provider.email,
          'phoneNumber': provider.phoneNumber,
          'photoURL': provider.photoURL,
        }).toList(),
      };

      await prefs.setString(_userDataKey, jsonEncode(userData));
      await prefs.setBool(_isLoggedInKey, true);
    } catch (e) {
      print('Error saving user data: $e');
    }
  }

  /// Get saved user data from shared preferences
  static Future<Map<String, dynamic>?> getUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString(_userDataKey);
      
      if (userDataString != null) {
        return jsonDecode(userDataString) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error getting user data: $e');
      return null;
    }
  }

  /// Check if user is logged in
  static Future<bool> isLoggedIn() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_isLoggedInKey) ?? false;
    } catch (e) {
      print('Error checking login status: $e');
      return false;
    }
  }

  /// Clear all user data (for logout)
  static Future<void> clearUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userDataKey);
      await prefs.setBool(_isLoggedInKey, false);
    } catch (e) {
      print('Error clearing user data: $e');
    }
  }

  /// Update specific user data fields
  static Future<void> updateUserData(Map<String, dynamic> updates) async {
    try {
      final currentData = await getUserData();
      if (currentData != null) {
        final updatedData = {...currentData, ...updates};
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userDataKey, jsonEncode(updatedData));
      }
    } catch (e) {
      print('Error updating user data: $e');
    }
  }

  /// Get user display name from preferences
  static Future<String?> getUserDisplayName() async {
    final userData = await getUserData();
    return userData?['displayName'] as String?;
  }

  /// Get user email from preferences
  static Future<String?> getUserEmail() async {
    final userData = await getUserData();
    return userData?['email'] as String?;
  }

  /// Get user photo URL from preferences
  static Future<String?> getUserPhotoURL() async {
    final userData = await getUserData();
    return userData?['photoURL'] as String?;
  }

  /// Get user UID from preferences
  static Future<String?> getUserUID() async {
    final userData = await getUserData();
    return userData?['uid'] as String?;
  }
}