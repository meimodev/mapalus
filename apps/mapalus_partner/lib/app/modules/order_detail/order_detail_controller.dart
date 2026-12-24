import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'order_detail_controller.g.dart';

@riverpod
Stream<OrderApp> orderDetail(Ref ref, String orderId) =>
    ref.watch(orderRepoProvider).readOrderDetailStream(orderId);
