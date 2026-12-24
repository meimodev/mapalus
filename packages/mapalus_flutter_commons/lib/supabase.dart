import 'package:mapalus_flutter_commons/repos/auth_repo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Both are public, like the Firebase options: what a user may see or do is decided in the database.
// Override with --dart-define to use the local stack.
const _url = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://mvvbqeojubriwvctamas.supabase.co',
);
const _publishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_tXd0me1xtNddSJierv11lA_s70OYTkX',
);

/// Call in `main()`, after `Firebase.initializeApp()`. Firebase does the login; Supabase trusts it
/// (ADR-0012), so `Supabase.instance.client.auth` must not be used.
Future<void> initSupabase() => Supabase.initialize(
  url: _url,
  publishableKey: _publishableKey,
  accessToken: AuthRepo.idToken,
);
