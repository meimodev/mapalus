import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/order_alarm/courier_alarm.dart';
import 'package:mapalus_partner/app/modules/order_alarm/shop_alarm.dart';

const orderAlarmPath = '/order-alarm';

/// Shows the alarm of [data] once, also when its banner is tapped after it opened by itself.
void openOrderAlarm(GoRouter router, Map<String, dynamic> data) {
  if (router.routerDelegate.currentConfiguration.isEmpty) {
    // The alarm started the app, and it has no first screen yet.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => openOrderAlarm(router, data),
    );
    return;
  }
  final top = router.state;
  if (top.matchedLocation != orderAlarmPath) {
    router.push(orderAlarmPath, extra: data);
  } else if ((top.extra as Map)['order_id'] != data['order_id']) {
    router.pushReplacement(orderAlarmPath, extra: data);
  } else {
    AlarmWindow.shown();
  }
}

/// The parts of `MainActivity` for the alarm. Does nothing on iOS.
abstract final class AlarmWindow {
  static const _channel = OptionalMethodChannel('mapalus/order_alarm');

  /// The alarm is on screen, so nothing else of the app can be seen over the lock screen.
  static Future<void> shown() => _channel.invokeMethod('shown');

  /// Back behind the lock screen.
  static Future<void> leave() => _channel.invokeMethod('leave');

  /// [leave], after asking to unlock the phone.
  static Future<void> unlock() => _channel.invokeMethod('unlock');

  /// Whether this phone may show the alarm, and full screen.
  static Future<bool> isAllowed() async =>
      await _channel.invokeMethod<bool>('isAllowed') ?? true;
}

/// An order that rings: for a kurir to take, or for a shop to accept. Can be over the lock screen, so it
/// shows nothing of the customer. ADR-0017.
class OrderAlarmScreen extends StatelessWidget {
  const OrderAlarmScreen({super.key, required this.data});

  /// Of the push: `type`, `order_id`, `title`, `body` and `seconds`.
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) => data['type'] == shopAlarmType
      ? ShopAlarm(data: data)
      : CourierAlarm(data: data);
}

/// What both alarms share: the time to answer, the ring, and the way out. Unanswered it closes itself,
/// and the database lets it ring again.
abstract class AlarmState<W extends ConsumerStatefulWidget>
    extends ConsumerState<W>
    with SingleTickerProviderStateMixin<W> {
  /// Of the push.
  Map<String, dynamic> get data;

  late final _push = ref.read(pushServiceProvider);
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: alarmDuration(data),
  );
  bool _silent = false;
  bool _gone = false;

  /// From the tap on, so that its own effect is not taken for somebody else's.
  bool answered = false;

  @override
  void initState() {
    super.initState();
    _time
      ..addStatusListener((status) {
        if (status.isCompleted && !answered) leave();
      })
      ..forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => AlarmWindow.shown());
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  /// Once: by the second time, the next order may be ringing.
  Future<void> silence() async {
    if (_silent) return;
    _silent = true;
    await _push.stopAlarm();
  }

  /// More time, for who is busy answering.
  void wait(Duration time) => _time
    ..duration = time
    ..forward(from: 0);

  /// Sends the answer. If that fails it can be tried again, while there is time.
  Future<T> answer<T>(Future<T> Function(OrderRepo repo) send) async {
    setState(() => answered = true);
    await silence();
    try {
      return await send(ref.read(orderRepoProvider));
    } catch (_) {
      answered = false;
      if (!_time.isAnimating) {
        Future.delayed(const Duration(seconds: 4), leave); // after the reason
      }
      rethrow;
    }
  }

  /// Somebody else answered, or the order was canceled.
  Future<void> tooLate() async {
    if (_gone || !mounted) return;
    setState(() => _gone = answered = true);
    await silence();
    await Future<void>.delayed(const Duration(seconds: 3));
    await leave();
  }

  Future<void> leave() async {
    if (!mounted) return;
    answered = true;
    final route = ModalRoute.of(context);
    Navigator.of(context).popUntil((r) => r == route || r.isFirst); // a sheet
    await silence();
    await AlarmWindow.leave(); // before anything else of the app shows
    if (mounted) context.canPop() ? context.pop() : context.go('/');
  }

  /// [goneText] is for [tooLate].
  Widget frame({
    required String title,
    required String goneText,
    required List<Widget> Function(BuildContext context) facts,
    required List<Widget> actions,
  }) => PopScope(
    canPop: false, // back would show the app over the lock screen
    child: OnBrandTile(
      builder: (context) => Scaffold(
        backgroundColor: context.colors.canvas,
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 24.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: _gone
                          ? MEmptyState(
                              icon: Icons.check_circle_outline_rounded,
                              title: 'Pesanan sudah tidak tersedia',
                              subtitle: goneText,
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Icon(
                                  Icons.notifications_active_rounded,
                                  size: 48,
                                  color: context.colors.brand,
                                ),
                                Gap.h16,
                                Text(
                                  title,
                                  style: context.text.h3,
                                  textAlign: TextAlign.center,
                                ),
                                Gap.h24,
                                ...facts(context),
                              ],
                            ),
                    ),
                  ),
                ),
                if (!_gone) ...[
                  Gap.h16,
                  ExcludeSemantics(
                    child: AnimatedBuilder(
                      animation: _time,
                      builder: (context, _) => LinearProgressIndicator(
                        value: 1 - _time.value,
                        color: context.colors.brand,
                        backgroundColor: context.colors.border,
                      ),
                    ),
                  ),
                  for (final action in actions) ...[Gap.h12, action],
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The amount this order brings, the largest text of an alarm.
class AlarmAmount extends StatelessWidget {
  const AlarmAmount(this.amount, {super.key, required this.label});

  final double amount;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          amount.formatBalance(),
          style: context.text.displayLg.tabular.copyWith(
            fontSize: 48.sp,
            height: 56 / 48,
            color: context.colors.brand,
          ),
        ),
      ),
      Text(
        label,
        style: context.text.bodyLg.copyWith(color: context.colors.inkLo),
      ),
      Gap.h24,
    ],
  );
}
