import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import 'fake_login.dart';

/// The local Supabase stack with full rights, to prepare and check what a test needs.
SupabaseClient localDatabase(String url) => SupabaseClient(
  url,
  localToken({'role': 'anon'}),
  accessToken: () async => localToken({'role': 'service_role'}),
);

/// One person's phone running [app] against the local stack. Everything is real except the Firebase
/// login (the SMS code is 123456) and push. Starts signed out, unless [signedIn].
class LocalPhone extends StatefulWidget {
  const LocalPhone({
    super.key,
    required this.url,
    required this.owner,
    required this.app,
    this.signedIn = false,
  });

  final String url;
  final FakeFirebaseUser owner;
  final Widget app;
  final bool signedIn;

  @override
  State<LocalPhone> createState() => _LocalPhoneState();
}

class _LocalPhoneState extends State<LocalPhone> {
  late final _firebase = FakeFirebaseAuth()
    ..phoneOwner = widget.owner
    ..currentUser = widget.signedIn ? widget.owner : null;
  late final _client = SupabaseClient(
    widget.url,
    localToken({'role': 'anon'}),
    accessToken: () async => _firebase.currentUser?.getIdToken(),
  );
  final _logger = LoggingService(
    minimumLevel: LogLevel.error,
  ).logger(LogCategory.general);

  @override
  void dispose() {
    _client.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    retry: retryNetwork,
    overrides: [
      supabaseServiceProvider.overrideWithValue(
        SupabaseService(_client, logger: _logger),
      ),
      onlineStorageServiceProvider.overrideWith(
        (ref) =>
            OnlineStorageService(_client, ref.watch(supabaseServiceProvider)),
      ),
      authRepoProvider.overrideWith((ref) {
        final repo = AuthRepo(
          _firebase,
          ref.watch(supabaseServiceProvider),
          logger: _logger,
        );
        ref.onDispose(repo.dispose);
        return repo;
      }),
      pushServiceProvider.overrideWithValue(_NoPush()),
    ],
    child: widget.app,
  );
}

class _NoPush extends Fake implements PushService {
  @override
  void followLogin(String app) {}
  @override
  Future<void> listen(void Function(Map<String, dynamic> data) onOpen) async {}
}
