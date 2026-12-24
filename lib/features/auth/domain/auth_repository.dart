/// The signed-in user, as much of it as the app needs. Keeps the Supabase
/// types out of screens and tests.
class AuthUser {
  const AuthUser({required this.id, this.email});

  final String id;
  final String? email;
}

/// Why an auth call failed. Screens turn this into a friendly message with
/// AppStrings.authError.
enum AuthFailureKind {
  invalidCredentials,
  emailNotConfirmed,
  emailTaken,
  weakPassword,
  invalidCode,
  rateLimited,

  /// The server answered, but could not send the email (usually the SMTP
  /// settings in the Supabase dashboard).
  emailNotSent,

  /// The server answered with a 5xx error.
  server,

  /// No answer at all: offline, DNS, CORS, timeout.
  network,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(this.kind, [this.detail]);

  final AuthFailureKind kind;

  /// The server's own message, for logs only. Never shown as-is.
  final String? detail;

  @override
  String toString() => 'AuthFailure($kind, $detail)';
}

/// Result of [AuthRepository.signUp].
enum SignUpOutcome {
  /// The project requires email confirmation: a code or link was sent and
  /// the user is not signed in yet.
  needsVerification,

  /// Email confirmation is off: the user is already signed in.
  signedIn,
}

/// Email and password auth (Roadmap Phase 4). Every method throws
/// [AuthFailure] on error.
abstract interface class AuthRepository {
  AuthUser? get currentUser;

  /// Emits the user on every sign in, sign out and token refresh.
  Stream<AuthUser?> get userChanges;

  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
  });

  Future<void> signIn({required String email, required String password});

  /// Confirms the account with the code from the sign-up email, which also
  /// signs the user in.
  Future<void> verifySignUpCode({required String email, required String code});

  Future<void> resendSignUpCode(String email);

  /// Emails a password reset code.
  Future<void> sendPasswordReset(String email);

  /// Checks the reset code, sets the new password and signs the user in.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  /// Checks [currentPassword] by signing in again, then sets
  /// [newPassword]. A wrong current password is
  /// [AuthFailureKind.invalidCredentials].
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<void> signOut();
}
