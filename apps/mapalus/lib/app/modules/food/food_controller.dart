import 'package:mapalus/app/modules/food/food_state.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'food_controller.g.dart';

@riverpod
class FoodNotifier extends _$FoodNotifier {
  @override
  Future<FoodState> build() async {
    final orderRepo = ref.read(orderRepoProvider);
    final productRepo = ref.read(productRepoProvider);
    final partnerRepo = ref.read(partnerRepoProvider);

    final streamLocalProductOrders = orderRepo.exposeLocalProductOrders();
    final sub = streamLocalProductOrders.listen((data) {
      if (data != null) {
        final current = state.value;
        if (current != null) {
          state = AsyncData(current.copyWith(productOrders: data));
        }
      }
    });
    ref.onDispose(sub.cancel);

    final initProducts = await orderRepo.readLocalProductOrders();
    final partners = await partnerRepo.readPartnersForHome();
    final open = {for (final partner in partners) partner.id};
    final products = await productRepo.readProducts(const GetProductRequest());

    return FoodState(
      productOrders: initProducts,
      partners: partners,
      products: [
        for (final product in products)
          if (product.status == ProductStatus.available &&
              open.contains(product.partnerId))
            product,
      ],
      loading: false,
    );
  }
}
