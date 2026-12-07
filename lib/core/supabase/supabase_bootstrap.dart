import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:plarita/core/supabase/supabase_config.dart';

/// Safe singleton bootstrapper for [Supabase].
///
/// When compile-time credentials (`SUPABASE_URL` & `SUPABASE_ANON_KEY`) are not
/// provided, [initialize] returns `false` and [clientOrNull] stays `null` so
/// the app runs seamlessly in offline/local mode (including widget tests).
class SupabaseBootstrap {
  SupabaseBootstrap._();

  static bool _initialized = false;

  static bool get isReady => _initialized;

  static SupabaseClient? get clientOrNull =>
      _initialized ? Supabase.instance.client : null;

  static User? get currentUser => clientOrNull?.auth.currentUser;

  static Future<bool> initialize() async {
    if (_initialized) return true;
    if (!SupabaseConfig.isConfigured) return false;

    try {
      await Supabase.initialize(
        url: SupabaseConfig.supabaseUrl,
        publishableKey: SupabaseConfig.supabaseAnonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
        ),
        debug: kDebugMode,
      );
      _initialized = true;
      return true;
    } catch (error) {
      debugPrint('Supabase initialization skipped: $error');
      return false;
    }
  }
}
