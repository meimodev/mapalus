import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show PostgresChangeEvent, SupabaseClient;

import 'fake_login.dart';

/// The local Supabase stack with full rights, to prepare and check what a test needs.
SupabaseClient localDatabase(String url) => SupabaseClient(
  url,
  localToken({'role': 'anon'}),
  accessToken: () async => localToken({'role': 'service_role'}),
);

/// One person's phone running [app] against the local stack. Everything is real except the Firebase
/// login (the SMS code is 123456) and push. Starts signed out, unless [signedIn]. With [rings] an order
/// alarm comes straight from the `notifications` table, as long as the app still runs.
class LocalPhone extends StatefulWidget {
  const LocalPhone({
    super.key,
    required this.url,
    required this.owner,
    required this.app,
    this.signedIn = false,
    this.rings = false,
  });

  final String url;
  final FakeFirebaseUser owner;
  final Widget app;
  final bool signedIn;
  final bool rings;

  @override
  State<LocalPhone> createState() => _LocalPhoneState();
}

class _LocalPhoneState extends State<LocalPhone> {
  late final _firebase = FakeFirebaseAuth()
    ..phoneOwner = widget.owner
    ..googleOwner = widget.owner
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
          FakeLocalStorage(), // the others in the test send codes too
          logger: _logger,
        );
        ref.onDispose(repo.dispose);
        return repo;
      }),
      pushServiceProvider.overrideWith(
        (ref) => widget.rings
            ? _LocalPush(
                _client,
                ref.watch(userRepoProvider),
                ref.watch(supabaseServiceProvider),
                logger: _logger,
              )
            : _NoPush(),
      ),
    ],
    child: widget.app,
  );
}

class _LocalPush extends PushService {
  _LocalPush(
    this._client,
    UserRepo users,
    SupabaseService db, {
    required super.logger,
  }) : super(_NoMessaging(), users, db);

  final SupabaseClient _client;

  @override
  void followLogin(String app) {}

  @override
  Future<void> listen(void Function(Map<String, dynamic> data) onOpen) async {
    // For a message sent by hand to a closed app; see local_app.dart.
    FirebaseMessaging.onBackgroundMessage(ringInBackground);
    await listenLocal(onOpen);
    _client
        .channel('local-push')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          callback: (change) {
            final row = change.newRecord;
            final data = <String, dynamic>{
              ...row['payload'] as Map,
              'title': row['title'],
              'body': row['body'],
            };
            if (!isAlarm(data)) return;
            ringForOrder(data);
            // As Firebase: only the app on screen hears of it directly.
            if (WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed) {
              onOpen(data);
            }
          },
        )
        .subscribe();
  }
}

class _NoMessaging extends Fake implements FirebaseMessaging {}

class _NoPush extends Fake implements PushService {
  @override
  void followLogin(String app) {}
  @override
  Future<void> listen(void Function(Map<String, dynamic> data) onOpen) async {}
}
