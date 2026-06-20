import 'dart:developer' as dev;

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/shared/app_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'firebase_options.dart';

// Background handler runs in a separate isolate; uses dev.log directly.
@pragma('vm:entry-point')
Future<void> _handleBackgroundMessage(RemoteMessage message) async {
  dev.log(
    'Received background message: ${message.messageId}',
    name: 'MESSAGING',
  );
}

Future<void> bootstrap() async {
  final log = LoggingService().logger(LogCategory.general);

  await HiveService().init();
  log.info('HiveService.init');

  // First-run onboarding flag — opened before runApp so the router redirect
  // resolves synchronously on cold start (REVAMP_PLAN Iter 6).
  await Hive.openBox<bool>('onboarding');
  log.info('onboarding box opened');

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  log.info('Firebase.initializeApp');

  // Integration tests pass --dart-define=useFirebaseEmulator=true. Inert in
  // shipped builds (kUseFirebaseEmulator is false). See ADR-0011.
  if (kUseFirebaseEmulator) {
    await connectFirebaseEmulators();
    log.info('connectFirebaseEmulators');
  }

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await FirebaseAppCheck.instance.activate(
    providerAndroid: const AndroidPlayIntegrityProvider(),
  );
  log.info('FirebaseAppCheck.activate');

  FirebaseMessaging.onBackgroundMessage(_handleBackgroundMessage);
  log.info('FirebaseMessaging.onBackgroundMessage registered');

  await Jiffy.setLocale('id');

  if (defaultTargetPlatform == TargetPlatform.iOS) {
    await FirebaseMessaging.instance.getAPNSToken();
    log.info('getAPNSToken');
  }
  await FirebaseMessaging.instance.setAutoInitEnabled(true);
  log.info('setAutoInitEnabled');
  await FirebaseMessaging.instance.subscribeToTopic('mapalus');
  log.info('subscribeToTopic mapalus');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await bootstrap();

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return ScreenUtilInit(
      designSize: const Size(360, 800),
      minTextAdapt: true,
      splitScreenMode: false,
      builder: (context, _) => MaterialApp.router(
        title: 'Mapalus',
        theme: appThemeData,
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.0)),
            child: child!,
          );
        },
      ),
    );
  }
}
