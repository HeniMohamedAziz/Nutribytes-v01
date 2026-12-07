import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';

class ProfileService {
  static final ProfileService instance = ProfileService._internal();
  ProfileService._internal();

  SupabaseClient get _supabase => SupabaseManager.instance.client;

  Future<Map<String, dynamic>> getProfile(String userId) async {
    return await _supabase.from('profiles').select().eq('id', userId).single();
  }

  Future<List<Map<String, dynamic>>> getScans(String userId) async {
    return await _supabase.from('scan_history').select('id').eq('user_id', userId);
  }

  Future<List<Map<String, dynamic>>> getFavorites(String userId) async {
    return await _supabase.from('favorites').select('id').eq('user_id', userId);
  }

  Future<String> uploadAvatar(String userId, File file, String filePath) async {
    await _supabase.storage.from('avatars').upload(filePath, file);
    return _supabase.storage.from('avatars').getPublicUrl(filePath);
  }

  Future<void> updateProfile(String userId, Map<String, dynamic> data) async {
    await _supabase.from('profiles').update(data).eq('id', userId);
  }
}
