import 'package:athena/app.dart';
import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/supabase/supabase_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!SupabaseConfig.isConfigured) {
    runApp(const _MissingConfigApp());
    return;
  }

  // Restores the saved session, so a returning user skips sign in.
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.anonKey,
  );
  // Learns which notification avatars are bundled, so none is fetched
  // and missed.
  await AthenaAvatars.load();
  runApp(const ProviderScope(child: AthenaApp()));
}

/// Shown when the app was started without the Supabase settings, instead
/// of failing on the first network call.
class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Supabase is not configured.\n\n'
              'Run with:\nflutter run --dart-define-from-file=env/dev.json\n\n'
              'env/dev.json needs SUPABASE_URL and the publishable key '
              '(never the secret key).',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
