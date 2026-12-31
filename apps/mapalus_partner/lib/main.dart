import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/app/modules/order_alarm/order_alarm.dart';
import 'package:mapalus_partner/shared/app_router.dart';

import 'firebase_options.dart';

Future<void> bootstrap() async {
  // Every font is bundled, so a missing one fails here instead of on someone's phone.
  GoogleFonts.config.allowRuntimeFetching = false;
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await initSupabase();

  await Hive.initFlutter();
  await HiveService().init();
  // Open before the first frame, so the router knows the chosen mode at once.
  await Hive.openBox<String>(partnerModeBox);
  await Jiffy.setLocale('id');

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await bootstrap();

  runApp(const ProviderScope(retry: retryNetwork, child: MyApp()));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  @override
  void initState() {
    super.initState();
    ref.read(pushServiceProvider)
      ..followLogin('partner')
      ..listen(_openNotification);
    // From here, because a screen under another one is paused.
    ref.listenManual(courierTrackingProvider, (_, _) {});
  }

  /// Opens the notification's order, or for a kurir the pool, or the balance.
  void _openNotification(Map<String, dynamic> data) {
    final orderId = data['order_id'];
    final router = ref.read(appRouterProvider);
    if (data['type'] == 'withdrawal' || data['type'] == 'top_up') {
      // One account that is both has two balances: the notice waits until they switch to the other service.
      final mode = ref.read(partnerModeProvider);
      if (data['partner_id'] != null) {
        if (mode?.isMerchant ?? false) router.push('/balance');
        return;
      }
      if (mode != PartnerMode.kurir) return;
      ref.read(kurirTabProvider.notifier).open(3);
      return router.go('/');
    }
    if (orderId is! String || orderId.isEmpty) return;
    if (isAlarm(data)) {
      // A shop's own orders ring in kurir mode too; that account still has the shop. A kurir on duty
      // may not have chosen a service on this phone yet.
      final user = ref.read(currentUserProvider);
      final isMine = data['type'] == shopAlarmType
          ? user?.partnerId != null
          : user != null &&
                !(ref.read(partnerModeProvider)?.isMerchant ?? false);
      if (isMine) return openOrderAlarm(router, data);
      ref.read(pushServiceProvider).stopAlarm();
      AlarmWindow.leave();
      return;
    }
    if (data['type'] == 'order_pool') {
      ref.read(kurirTabProvider.notifier).open(1);
      return router.go('/');
    }
    router.push('/order-detail', extra: orderId);
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(currentThemeModeProvider);

    return ScreenUtilInit(
      designSize: const Size(360, 800),
      minTextAdapt: true,
      splitScreenMode: false,
      builder: (context, _) => MaterialApp.router(
        title: 'Mapalus Partner',
        theme: appLightTheme,
        darkTheme: appDarkTheme,
        themeMode: themeMode,
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        builder: phoneAppBuilder,
        // Flutter's own texts, such as the date picker's.
        locale: const Locale('id'),
        supportedLocales: const [Locale('id')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
      ),
    );
  }
}
