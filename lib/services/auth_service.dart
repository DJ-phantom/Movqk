import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign up with email and password
  Future<UserCredential?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      print('AuthService: Starting signup process');
      print('AuthService: Email: $email');
      print('AuthService: Name: $name');
      
      // Create user directly without checking existence first (Firebase will handle duplicates)
      print('AuthService: Creating user with Firebase Auth...');
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Signup timed out. Please check your internet connection and try again.');
        },
      );
      print('AuthService: User created successfully. UID: ${result.user?.uid}');

      // Send email verification immediately
      print('AuthService: Sending email verification...');
      await result.user?.sendEmailVerification().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          print('AuthService: Email verification timeout, but continuing...');
        },
      );
      print('AuthService: Email verification sent');

      // Create user document in Firestore
      if (result.user != null) {
        print('AuthService: Creating Firestore document...');
        await _firestore.collection('users').doc(result.user!.uid).set({
          'name': name,
          'email': email,
          'role': '', // Will be set during role selection
          'isOnline': false,
          'createdAt': DateTime.now().toIso8601String(),
        }).timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            print('AuthService: Firestore timeout, but user created successfully');
          },
        );
        print('AuthService: Firestore document created successfully');
      }

      print('AuthService: Signup process completed successfully');
      return result;
    } on FirebaseAuthException catch (e) {
      print('AuthService: FirebaseAuthException caught: ${e.code} - ${e.message}');
      String errorMessage;
      switch (e.code) {
        case 'weak-password':
          errorMessage = 'The password provided is too weak.';
          break;
        case 'email-already-in-use':
          errorMessage = 'An account already exists for this email.';
          break;
        case 'invalid-email':
          errorMessage = 'The email address is not valid.';
          break;
        case 'network-request-failed':
          errorMessage = 'Network error. Please check your internet connection.';
          break;
        default:
          errorMessage = e.message ?? 'An error occurred during sign up.';
      }
      throw Exception(errorMessage);
    } catch (e) {
      print('AuthService: General exception caught: $e');
      throw Exception('Sign up failed: ${e.toString()}');
    }
  }

  // Sign in with email and password
  Future<UserCredential?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result;
    } on FirebaseAuthException catch (e) {
      String errorMessage;
      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'No account found with this email.';
          break;
        case 'wrong-password':
          errorMessage = 'Incorrect password.';
          break;
        case 'invalid-email':
          errorMessage = 'The email address is not valid.';
          break;
        case 'user-disabled':
          errorMessage = 'This account has been disabled.';
          break;
        case 'too-many-requests':
          errorMessage = 'Too many failed attempts. Please try again later.';
          break;
        case 'network-request-failed':
          errorMessage = 'Network error. Please check your internet connection.';
          break;
        default:
          errorMessage = e.message ?? 'An error occurred during sign in.';
      }
      throw Exception(errorMessage);
    } catch (e) {
      throw Exception('Sign in failed: ${e.toString()}');
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw Exception('Sign out failed: ${e.toString()}');
    }
  }

  // Check if email is verified
  bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;

  // Reload user to check verification status
  Future<void> reloadUser() async {
    await _auth.currentUser?.reload();
  }

  // Resend verification email
  Future<void> resendVerificationEmail() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  // Get user data from Firestore
  Future<UserModel?> getUserData() async {
    try {
      if (_auth.currentUser == null) return null;
      
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();
      
      if (doc.exists) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get user data: ${e.toString()}');
    }
  }

  // Update user role
  Future<void> updateUserRole(String role) async {
    try {
      print('AuthService: Updating user role to $role');
      if (_auth.currentUser == null) {
        throw Exception('No authenticated user found');
      }
      
      print('AuthService: Current user ID: ${_auth.currentUser!.uid}');
      
      await _firestore.collection('users').doc(_auth.currentUser!.uid).update({
        'role': role,
      }).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Update role operation timed out');
        },
      );
      
      print('AuthService: Role updated successfully');
    } catch (e) {
      print('AuthService: Error updating role: $e');
      throw Exception('Failed to update role: ${e.toString()}');
    }
  }
}