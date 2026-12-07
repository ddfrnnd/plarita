import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:plarita/core/supabase/supabase_bootstrap.dart';
import 'package:plarita/core/supabase/supabase_config.dart';

/// User-facing authentication error.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Handles Email/Password and Google Sign-In flows backed by Supabase Auth.
class PlaritaAuthService {
  PlaritaAuthService({SupabaseClient? client}) : _overrideClient = client;

  final SupabaseClient? _overrideClient;
  static bool _googleInitialized = false;

  SupabaseClient? get _client =>
      _overrideClient ?? SupabaseBootstrap.clientOrNull;

  bool get isAvailable => _client != null;

  User? get currentUser => _client?.auth.currentUser;

  Stream<AuthState> get onAuthStateChange =>
      _client?.auth.onAuthStateChange ?? const Stream<AuthState>.empty();

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const AuthFailure(
        'Supabase is not configured yet. Add SUPABASE_URL and SUPABASE_ANON_KEY in .env.json.',
      );
    }
    return client;
  }

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    try {
      return await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (e) {
      throw AuthFailure(_friendlyAuthError(e.message));
    } catch (_) {
      throw const AuthFailure('Sign in failed. Please check your connection.');
    }
  }

  /// Signs up with email and password.
  ///
  /// Returns `true` if the user is immediately signed in (email confirmation
  /// disabled), or `false` if email verification is required first.
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final client = _requireClient();
    try {
      final response = await client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': displayName.trim()},
        emailRedirectTo: kIsWeb ? null : SupabaseConfig.redirectUrl,
      );
      return response.session != null;
    } on AuthException catch (e) {
      throw AuthFailure(_friendlyAuthError(e.message));
    } catch (_) {
      throw const AuthFailure('Could not create account. Please try again.');
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final client = _requireClient();
    try {
      await client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: kIsWeb ? null : SupabaseConfig.redirectUrl,
      );
    } on AuthException catch (e) {
      throw AuthFailure(_friendlyAuthError(e.message));
    } catch (_) {
      throw const AuthFailure('Could not send password reset email.');
    }
  }

  /// Authenticates with Google.
  ///
  /// Uses native Google Sign-In (`google_sign_in` v7 + `signInWithIdToken`)
  /// on Android/iOS when `GOOGLE_WEB_CLIENT_ID` is configured; otherwise falls
  /// back cleanly to Supabase hosted Google OAuth with deep-link redirect.
  Future<void> signInWithGoogle() async {
    final client = _requireClient();

    final isMobile = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);

    if (isMobile && SupabaseConfig.hasGoogleClientId) {
      try {
        await _ensureGoogleInitialized();
        if (GoogleSignIn.instance.supportsAuthenticate()) {
          const scopes = ['email', 'profile'];
          final account = await GoogleSignIn.instance.authenticate(
            scopeHint: scopes,
          );
          final idToken = account.authentication.idToken;
          if (idToken == null || idToken.isEmpty) {
            throw const AuthFailure('Could not retrieve Google ID token.');
          }
          final authz = await account.authorizationClient
              .authorizationForScopes(scopes);

          await client.auth.signInWithIdToken(
            provider: OAuthProvider.google,
            idToken: idToken,
            accessToken: authz?.accessToken,
          );
          return;
        }
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) {
          throw const AuthFailure('Google Sign-In was canceled.');
        }
        throw AuthFailure(
          e.description ?? 'Google Sign-In failed (${e.code.name}).',
        );
      } on AuthException catch (e) {
        throw AuthFailure(_friendlyAuthError(e.message));
      }
    }

    // Fallback: Supabase browser OAuth flow (Web, Desktop, or mobile without native client ID)
    try {
      await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : SupabaseConfig.redirectUrl,
      );
    } on AuthException catch (e) {
      throw AuthFailure(_friendlyAuthError(e.message));
    } catch (_) {
      throw const AuthFailure('Could not start Google Sign-In.');
    }
  }

  Future<void> signOut() async {
    final client = _client;
    if (client != null) {
      await client.auth.signOut();
    }
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Ignore if Google session was already cleared.
      }
    }
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    final iosClientId = defaultTargetPlatform == TargetPlatform.iOS &&
            SupabaseConfig.googleIosClientId.trim().isNotEmpty
        ? SupabaseConfig.googleIosClientId.trim()
        : null;

    await GoogleSignIn.instance.initialize(
      clientId: iosClientId,
      serverClientId: SupabaseConfig.googleWebClientId.trim(),
    );
    _googleInitialized = true;
  }

  static String _friendlyAuthError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (lower.contains('user already registered')) {
      return 'An account with this email already exists.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Please verify your email address before signing in.';
    }
    if (lower.contains('password should be at least')) {
      return 'Password must be at least 6 characters.';
    }
    return raw;
  }
}
