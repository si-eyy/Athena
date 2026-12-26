import 'dart:async';

import 'package:athena/l10n/app_strings.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Runs [call]. If the server says the sign-in has expired, renews it and
/// runs [call] once more.
///
/// Supabase's client decides when to renew from the device's clock. On a
/// device whose clock runs slow it keeps sending an expired sign-in, and
/// every request fails until that clock catches up. The server turns such a
/// request away before doing anything, so running it again is safe.
Future<T> withFreshSession<T>(
  SupabaseClient db,
  Future<T> Function() call,
) async {
  try {
    return await call();
  } on PostgrestException catch (e) {
    if (!_signInExpired(e)) rethrow;
    await db.auth.refreshSession();
    return call();
  }
}

/// PGRST303 is PostgREST's code for a token it no longer accepts; older
/// servers send PGRST301.
bool _signInExpired(PostgrestException e) =>
    e.code == 'PGRST303' ||
    e.code == 'PGRST301' ||
    e.message.toLowerCase().contains('jwt expired');

/// Whether [error] means the server was not reached.
bool isOffline(Object error) {
  if (error is AuthRetryableFetchException || error is TimeoutException) {
    return true;
  }
  // http's ClientException, or a SocketException.
  final text = '$error';
  return text.contains('ClientException') || text.contains('SocketException');
}

/// What to tell the user when something could not be loaded.
String loadErrorText(Object error) => error is PostgrestException
    ? AppStrings.loadRefused(error.code ?? '?')
    : AppStrings.loadFailed;

/// What to tell the user when saving failed with [error]. Blames the
/// connection only when nothing reached the server.
String saveErrorText(Object error) {
  if (error is AuthException && error is! AuthRetryableFetchException) {
    return AppStrings.saveSignInExpired;
  }
  if (error is PostgrestException) {
    return AppStrings.saveRefused(error.code ?? '?');
  }
  return AppStrings.saveFailed;
}
