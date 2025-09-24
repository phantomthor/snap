import 'package:firebase_auth/firebase_auth.dart';
import 'package:logger/logger.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:snap/constants/api_endpoints.dart';
import 'package:snap/services/api_service.dart';
import 'package:snap/services/user_preferences_service.dart';

var logger = Logger(printer: PrettyPrinter());

class GoogleSignInService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  static bool initialized = false;

  static Future<void> initSignin() async {
    if (initialized) return;
    await _googleSignIn.initialize(
      serverClientId:
          "730043333645-4bkd8b3nkorjelqhsrsi87sh8rgd68gh.apps.googleusercontent.com",
    );
    initialized = true;
  }

  static Future<UserCredential> signInWithGoogle() async {
    try {
      initSignin();
      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
      final idToken = googleUser.authentication.idToken;
      final authourizationClient = googleUser.authorizationClient;

      GoogleSignInClientAuthorization? authourization =
          await authourizationClient.authorizationForScopes([
            "email",
            "profile",
          ]);

      final accessToken = authourization?.accessToken;

      if (accessToken == null) {
        final authourization2 = await authourizationClient
            .authorizationForScopes(["email", "profile"]);

        if (authourization2 == null) {
          throw FirebaseAuthException(code: "error", message: "error");
        }
        authourization = authourization2;
      }

      final credentials = GoogleAuthProvider.credential(
        accessToken: accessToken,
        idToken: idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(
        credentials,
      );

      final User? user = userCredential.user;
      logger.d("User: $user");

      if (user != null) {
        // Save user data to shared preferences
        await UserPreferencesService.saveUserData(user);
        
        await dio.post(
          ApiEndpoints.goolgeLogin,
          data: {
            "email": user.email,
            "name": user.displayName,
            "googleId": user.uid,
            "photoURL": user.photoURL,
          },
        );
      }
      return userCredential;
    } on Exception catch (e) {
      print("Error: $e");
      rethrow;
    }
  }

  static Future<void> signOut() async {
    try {
      await _auth.signOut();
      await _googleSignIn.signOut();
      // Clear user data from shared preferences
      await UserPreferencesService.clearUserData();
    } on Exception catch (e) {
      print("Error: $e");
    }
  }

  static User? currentUser() {
    try {
      final user = _auth.currentUser;
      return user;
    } on Exception catch (e) {
      print("Error: $e");
      return null;
    }
  }

  /// Check if user is logged in using shared preferences
  static Future<bool> isUserLoggedIn() async {
    try {
      // First check Firebase Auth
      final firebaseUser = _auth.currentUser;
      if (firebaseUser != null) {
        return true;
      }
      
      // Then check shared preferences
      return await UserPreferencesService.isLoggedIn();
    } catch (e) {
      print("Error checking login status: $e");
      return false;
    }
  }

  /// Get user data from shared preferences when Firebase user is not available
  static Future<Map<String, dynamic>?> getUserDataFromPreferences() async {
    try {
      return await UserPreferencesService.getUserData();
    } catch (e) {
      print("Error getting user data from preferences: $e");
      return null;
    }
  }

  /// Restore user session from shared preferences
  static Future<bool> restoreUserSession() async {
    try {
      final isLoggedIn = await UserPreferencesService.isLoggedIn();
      final userData = await UserPreferencesService.getUserData();
      
      // If user data exists in preferences but no Firebase user,
      // the session is still valid from app perspective
      return isLoggedIn && userData != null;
    } catch (e) {
      print("Error restoring user session: $e");
      return false;
    }
  }
}
