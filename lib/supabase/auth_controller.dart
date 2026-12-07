import 'dart:math';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_init.dart';

class AuthController {
  final SupabaseClient _supabase = SupabaseManager.instance.client;

  // / Sign in with email and password
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw Exception('Authentication failed');
      }

      // After successful login, ensure profile exists
      await _ensureProfileExists(response.user!.id, email);
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to sign in: ${e.toString()}');
    }
  }

  // / Sign up with email and password
  Future<User> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    try {
      // Step 1: Create user in Supabase Auth (only email/password)
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw Exception('Registration failed');
      }

      // Step 2: Create profile in profiles table with additional data
      await _createUserProfile(
        userId: response.user!.id,
        email: email,
        fullName: fullName,
        phone: phone,
      );

      return response.user!;
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to sign up: ${e.toString()}');
    }
  }

  // / Generate username from fullName
  String _generateUsername(String fullName, String email) {
    // Clean the full name for username
    final cleanName = fullName.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    final emailPrefix = email.split('@').first.toLowerCase();

    // Create username like: john_doe123
    if (cleanName.length > 3) {
      return cleanName.substring(0, min(8, cleanName.length));
    } else {
      return emailPrefix.substring(0, min(8, emailPrefix.length));
    }
  }

  // / Create user profile in the profiles table
  Future<void> _createUserProfile({
    required String userId,
    required String email,
    required String fullName,
    required String phone,
    String? avatarUrl,
    String bio = '',
  }) async {
    try {
      final username = _generateUsername(fullName, email);

      await _supabase.from('profiles').insert({
        'id': userId, // Links to auth.users.id
        'email': email,
        'username': username,
        'full_name': fullName,
        'phone': phone,
        'avatar_url': avatarUrl,
        'role': 'user', // Default role for new users
        'bio': bio,
        'created_at': DateTime.now().toIso8601String(),
      });

      debugPrint('✅ Profile created for user: $userId');
      debugPrint('   Email: $email');
      debugPrint('   Username: $username');
      debugPrint('   Full Name: $fullName');
      debugPrint('   Phone: $phone');
      debugPrint('   Role: user');
    } catch (e) {
      debugPrint('❌ Profile creation error: $e');
      // If profile creation fails, we should probably delete the auth user
      // or handle the error appropriately
      rethrow;
    }
  }

  // / Ensure profile exists for existing users
  Future<void> _ensureProfileExists(String userId, String email) async {
    try {
      final profile = await _supabase
          .from('profiles')
          .select('id')
          .eq('id', userId)
          .maybeSingle();

      if (profile == null) {
        // Profile doesn't exist (might be old user from before profiles existed)
        // Create a basic profile with email only
        await _supabase.from('profiles').insert({
          'id': userId,
          'email': email,
          'username': email.split('@').first,
          'full_name': email.split('@').first,
          'phone': '',
          'role': 'user',
          'bio': '',
          'created_at': DateTime.now().toIso8601String(),
        });
        debugPrint('📝 Created missing profile for existing user: $userId');
      }
    } catch (e) {
      debugPrint('⚠️ Error ensuring profile exists: $e');
      // Don't block login if profile check fails
    }
  }

  // / Get current user
  User? get currentUser {
    return _supabase.auth.currentUser;
  }

  // / Check if user is logged in
  bool get isLoggedIn {
    return _supabase.auth.currentUser != null;
  }

  // / Get user profile from profiles table
  Future<Map<String, dynamic>?> getUserProfile() async {
    if (currentUser == null) return null;

    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', currentUser!.id)
          .maybeSingle();

      return response;
    } catch (e) {
      debugPrint('Error getting profile: $e');
      return null;
    }
  }

  // / Update user profile
  Future<void> updateProfile({
    String? username,
    String? fullName,
    String? phone,
    String? avatarUrl,
    String? bio,
  }) async {
    if (currentUser == null) return;

    try {
      final updates = <String, dynamic>{};
      if (username != null) updates['username'] = username;
      if (fullName != null) updates['full_name'] = fullName;
      if (phone != null) updates['phone'] = phone;
      if (avatarUrl != null) updates['avatar_url'] = avatarUrl;
      if (bio != null) updates['bio'] = bio;

      if (updates.isNotEmpty) {
        await _supabase
            .from('profiles')
            .update(updates)
            .eq('id', currentUser!.id);
      }
    } catch (e) {
      throw Exception('Failed to update profile: ${e.toString()}');
    }
  }

  // / Sign out
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      throw Exception('Failed to sign out: ${e.toString()}');
    }
  }

  // / Reset password
  Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: 'nutribytev01://reset-password',
      );
    } catch (e) {
      throw Exception('Failed to reset password: ${e.toString()}');
    }
  }

  // / Update password
  Future<void> updatePassword(String newPassword) async {
    try {
      await _supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );
    } catch (e) {
      throw Exception('Failed to update password: ${e.toString()}');
    }
  }

  // / Stream to listen to auth state changes
  Stream<AuthState> get authStateChanges {
    return _supabase.auth.onAuthStateChange;
  }

  // / Get session
  Session? get session {
    return _supabase.auth.currentSession;
  }
}