import 'dart:async';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/order_detail/order_detail_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'order_detail_controller.g.dart';

@riverpod
class OrderDetailController extends _$OrderDetailController {
  StreamSubscription<OrderApp>? _subscription;

  @override
  Future<OrderDetailState> build() async {
    ref.onDispose(() => _subscription?.cancel());
    return const OrderDetailState();
  }

  void init(OrderApp order) async {
    final orderRepo = ref.read(orderRepoProvider);
    final userRepo = ref.read(userRepoProvider);

    state = AsyncData(state.requireValue.copyWith(loading: true));

    listenToOrderDetail(orderRepo, order.id);

    final orderBy = await userRepo
        .getUser(GetUserRequest(documentId: order.orderBy.documentId));

    state = AsyncData(state.requireValue.copyWith(order: order, loading: false, orderBy: orderBy));
  }

  void listenToOrderDetail(OrderRepo orderRepo, String orderId) {
    _subscription?.cancel();
    _subscription = orderRepo.readOrderDetailStream(orderId).listen(
      (event) {
        if (!state.requireValue.loading) {
          state = AsyncData(state.requireValue.copyWith(loading: true));
        }
        state = AsyncData(state.requireValue.copyWith(order: event, loading: false));
      },
    );
  }

  void onPressedViewPhone() {
    final phone = state.requireValue.order!.orderBy.phone.phoneCleanUseCountryCode;
    final phoneUri = Uri.parse("tel:$phone");
    launchUrl(phoneUri);
  }

  void onPressedViewMaps() {
    final latitude = state.requireValue.order!.delivery!.destination.latitude;
    final longitude = state.requireValue.order!.delivery!.destination.longitude;
    final url =
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude';

    // ignore: deprecated_member_use
    launch(url);
  }

  void onPressedViewWhatsApp() {
    final phone = state.requireValue.order!.orderBy.phone.phoneCleanUseCountryCode;
    final waUri = Uri.parse('whatsapp://send?phone=$phone');
    launchUrl(waUri);
  }

  void onPressedAccept() async {
    final orderRepo = ref.read(orderRepoProvider);
    final appRepo = ref.read(appRepoProvider);

    state = AsyncData(state.requireValue.copyWith(loading: true));
    final updated = state.requireValue.order!.copyWith(
      status: OrderStatus.accepted,
      lastUpdate: DateTime.now(),
    );
    await orderRepo.updateOrder(UpdateOrderRequest(orderApp: updated));
    await appRepo.sendNotification(
      PostNotificationRequest(
        title: "Pesanan Diterima !",
        body:
            "Pesanan anda telah diterima, setelah selesai akan kami kabari yaaa",
        destination: state.requireValue.orderBy?.fcmToken ?? "",
      ),
    );
  }

  void onPressedReject() async {
    final orderRepo = ref.read(orderRepoProvider);
    final appRepo = ref.read(appRepoProvider);

    state = AsyncData(state.requireValue.copyWith(loading: true));
    final updated = state.requireValue.order!.copyWith(
      status: OrderStatus.rejected,
      lastUpdate: DateTime.now(),
    );
    await orderRepo.updateOrder(UpdateOrderRequest(orderApp: updated));
    await appRepo.sendNotification(
      PostNotificationRequest(
        title: "Pesanan Dibatalkan !",
        body:
            "Pesanan anda telah ditolak oleh partner, silahkan coba lagi nanti yaaa",
        destination: state.requireValue.orderBy?.fcmToken ?? "",
      ),
    );
  }

  void onPressedDeliver() async {
    final orderRepo = ref.read(orderRepoProvider);
    final appRepo = ref.read(appRepoProvider);

    state = AsyncData(state.requireValue.copyWith(loading: true));
    final updated = state.requireValue.order!.copyWith(
      status: OrderStatus.delivered,
      delivery: state.requireValue.order!.delivery?.copyWith(lastUpdate: DateTime.now()),
      lastUpdate: DateTime.now(),
    );
    await orderRepo.updateOrder(UpdateOrderRequest(orderApp: updated));
    await appRepo.sendNotification(
      PostNotificationRequest(
        title: "Pesanan Dikirim !",
        body:
            "Yay! pesanan sedang dalam perjalanan menuju tujuan, mohon tunggu sebentar yaaa",
        destination: state.requireValue.orderBy?.fcmToken ?? "",
      ),
    );
  }

  void onPressedSeeTransferStatus() {
    final adminPhone = AppRepo.adminPhone.phoneCleanUseCountryCode;
    final order = state.requireValue.order!;
    final message = "*TRANSFER CHECK*\n\n"
        "${order.id}\n\n"
        "${order.orderBy.name} - ${order.orderBy.phone.phoneCleanUseZero}\n"
        "${order.payment.amount.formatNumberToCurrency()}\n\n"
        "_${DateTime.now().ddMmmmYyyy} ${DateTime.now().HHmm}_\n";
    final waUri = Uri.parse('whatsapp://send?phone=$adminPhone&text=$message');
    launchUrl(waUri);
  }
}
