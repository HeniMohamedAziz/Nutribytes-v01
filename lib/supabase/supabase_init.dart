import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseManager {
  static final SupabaseManager _instance = SupabaseManager._internal();
  factory SupabaseManager() => _instance;
  SupabaseManager._internal();

  late final SupabaseClient client;
  late final GoTrueClient auth;

  static SupabaseManager get instance => _instance;

  static const String _supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String _supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  Future<void> initialize() async {
    if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty) {
      throw StateError(
        'Missing Supabase configuration. Pass SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define or --dart-define-from-file.',
      );
    }

    await Supabase.initialize(
      url: _supabaseUrl,
      anonKey: _supabaseAnonKey,
      debug: kDebugMode,
    );

    client = Supabase.instance.client;
    auth = client.auth;
  }

  Future<void> handleDeepLink(Uri uri) async {
    if (uri.host == 'login-callback' || uri.host == 'reset-password') {
      await client.auth.getSessionFromUrl(uri);
    }
  }
}
