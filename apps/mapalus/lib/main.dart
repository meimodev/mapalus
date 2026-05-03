import 'dart:developer' show log;

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/shared/app_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'firebase_options.dart';

Future<void> _handleBackgroundMessage(RemoteMessage message) async {
  log('[FCM Background] Received message: ${message.messageId}');
}

Future<void> bootstrap() async {
  await HiveService().init();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  await FirebaseAppCheck.instance.activate(
    providerAndroid: const AndroidPlayIntegrityProvider(),
  );
  FirebaseMessaging.onBackgroundMessage(_handleBackgroundMessage);
  await Jiffy.setLocale('id');

  if (defaultTargetPlatform == TargetPlatform.iOS) {
    await FirebaseMessaging.instance.getAPNSToken();
  }
  await FirebaseMessaging.instance.setAutoInitEnabled(true);
  await FirebaseMessaging.instance.subscribeToTopic('mapalus');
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
