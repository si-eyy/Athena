import 'dart:async';

import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

/// [AuthRepository] backed by Supabase Auth.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth);

  final GoTrueClient _auth;

  static AuthUser? _map(User? user) =>
      user == null ? null : AuthUser(id: user.id, email: user.email);

  @override
  AuthUser? get currentUser => _map(_auth.currentUser);

  @override
  Stream<AuthUser?> get userChanges =>
      _auth.onAuthStateChange.map((state) => _map(state.session?.user));

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
  }) => _guard(() async {
    final res = await _auth.signUp(email: email, password: password);
    // With "Confirm email" on, Supabase returns a user but no session. For
    // an address that is already registered it returns the same shape (so
    // nobody can probe which emails have accounts): the verify screen tells
    // the user to log in instead if no code arrives.
    return res.session == null
        ? SignUpOutcome.needsVerification
        : SignUpOutcome.signedIn;
  });

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _auth.signInWithPassword(email: email, password: password));

  @override
  Future<void> verifySignUpCode({
    required String email,
    required String code,
  }) => _guard(
    () => _auth.verifyOTP(email: email, token: code, type: OtpType.signup),
  );

  @override
  Future<void> resendSignUpCode(String email) =>
      _guard(() => _auth.resend(email: email, type: OtpType.signup));

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.resetPasswordForEmail(email));

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => _guard(() async {
    await _auth.verifyOTP(email: email, token: code, type: OtpType.recovery);
    await _auth.updateUser(UserAttributes(password: newPassword));
  });

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _guard(() async {
    final email = _auth.currentUser?.email;
    if (email == null) {
      throw const AuthFailure(AuthFailureKind.invalidCredentials);
    }
    await _auth.signInWithPassword(email: email, password: currentPassword);
    await _auth.updateUser(UserAttributes(password: newPassword));
  });

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AuthRetryableFetchException catch (e) {
      // gotrue uses this both for "no answer" and for any 5xx answer.
      throw AuthFailure(retryableKind(e.statusCode, e.message), e.message);
    } on AuthException catch (e) {
      throw AuthFailure(kindFor(e.code, e.statusCode), e.message);
    } on TimeoutException catch (e) {
      throw AuthFailure(AuthFailureKind.network, e.message);
    }
  }

  /// A retryable error with no status never reached the server. A 5xx about
  /// sending ("Error sending confirmation email", "Error sending recovery
  /// email") means the SMTP settings are wrong or the mail server refused.
  static AuthFailureKind retryableKind(String? status, String message) {
    if (status == null) return AuthFailureKind.network;
    final m = message.toLowerCase();
    if (m.contains('sending') && m.contains('email')) {
      return AuthFailureKind.emailNotSent;
    }
    return AuthFailureKind.server;
  }

  /// Maps Supabase Auth error codes
  /// (https://supabase.com/docs/guides/auth/debugging/error-codes).
  static AuthFailureKind kindFor(String? code, [String? status]) {
    switch (code) {
      case 'invalid_credentials':
        return AuthFailureKind.invalidCredentials;
      case 'email_not_confirmed':
        return AuthFailureKind.emailNotConfirmed;
      case 'user_already_exists':
      case 'email_exists':
        return AuthFailureKind.emailTaken;
      case 'weak_password':
        return AuthFailureKind.weakPassword;
      case 'otp_expired':
      case 'otp_disabled':
        return AuthFailureKind.invalidCode;
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return AuthFailureKind.rateLimited;
    }
    if (status == '429') return AuthFailureKind.rateLimited;
    return AuthFailureKind.unknown;
  }
}
