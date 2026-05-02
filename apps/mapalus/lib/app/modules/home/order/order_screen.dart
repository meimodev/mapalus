import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/shared/routes.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

class OrderScreen extends ConsumerStatefulWidget {
  const OrderScreen({super.key});

  @override
  ConsumerState<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  List<OrderApp> orders = [];
  bool loading = true;
  UserApp? signedUser;

  @override
  void initState() {
    super.initState();
    fetchOrders();
  }

  void fetchOrders() async {
    final orderRepo = ref.read(orderRepoProvider);
    final userRepo = ref.read(userRepoProvider);

    if (!loading) {
      setState(() {
        loading = true;
      });
    }
    signedUser = await userRepo.getSignedUser();
    if (signedUser == null) {
      setState(() {
        loading = false;
      });
      return;
    }
    orders = await orderRepo.readOrders(
      GetOrdersRequest(userApp: signedUser),
    );
    orders.sort((a, b) => b.createdAt.millisecondsSinceEpoch
        .compareTo(a.createdAt.millisecondsSinceEpoch));
    setState(() {
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ScreenWrapper(
      padding: EdgeInsets.only(
        left: BaseSize.w12,
        right: BaseSize.w12,
        top: BaseSize.h24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Orders',
            textAlign: TextAlign.center,
            style: BaseTypography.displayLarge.bold.toPrimary,
          ),
          Gap.h24,
          LoadingWrapper(
            loading: loading,
            child: orders.isEmpty
                ? signedUser != null
                    ? Text(
                        'Tidak Ada Pesanan -_-',
                        style: BaseTypography.bodyMedium,
                        textAlign: TextAlign.center,
                      )
                    : Text(
                        'Masuk ke akun untuk melihat pesanan',
                        textAlign: TextAlign.center,
                        style: BaseTypography.bodyMedium,
                      )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: orders.length,
                    separatorBuilder: (context, index) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Gap.h6,
                        Container(
                          color: BaseColor.black.withValues(alpha: .125),
                          height: 1,
                        ),
                        Gap.h6,
                      ],
                    ),
                    itemBuilder: (context, index) => Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: BaseSize.w4,
                        vertical: BaseSize.w4,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(),
                        borderRadius:
                            BorderRadius.circular(BaseSize.radiusSm),
                      ),
                      child: CardOrder(
                        order: orders[index],
                        onPressed: () async {
                          if (context.mounted) {
                            await context.pushNamed(
                              Routes.orderDetail,
                              extra: orders[index].toJson(),
                            );
                            await Future.delayed(const Duration(seconds: 1));
                            fetchOrders();
                          }
                        },
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
