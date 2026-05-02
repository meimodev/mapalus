import 'package:mapalus/app/modules/search/search_state.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'search_controller.g.dart';

@riverpod
class SearchNotifier extends _$SearchNotifier {
  Debounce? _debounce;

  @override
  Future<SearchState> build(String? partnerId) async {
    final orderRepo = ref.read(orderRepoProvider);
    final productRepo = ref.read(productRepoProvider);

    _debounce = Debounce(const Duration(milliseconds: 240));

    ref.onDispose(() {
      _debounce?.dispose();
    });

    final streamLocalProductOrders = orderRepo.exposeLocalProductOrders();
    streamLocalProductOrders.listen((data) {
      if (data != null) {
        final current = state.value;
        if (current != null) {
          state = AsyncData(current.copyWith(productOrders: data));
        }
      }
    });

    List<Product> products = [];
    if (partnerId != null) {
      products = await productRepo.readProducts(
        GetProductRequest(partnerId: partnerId),
      );
    }

    final tempProducts =
        await productRepo.readProducts(const GetProductRequest());

    if (partnerId == null) {
      products = tempProducts;
    }

    return SearchState(
      products: products,
      tempProducts: tempProducts,
      loading: false,
    );
  }

  void onChangedSearchText(String value) {
    _debounce?.call(() async {
      final current = state.value;
      if (current == null) return;
      state = AsyncData(current.copyWith(loading: true));
      await Future.delayed(const Duration(milliseconds: 400));
      final filtered = current.tempProducts
          .where(
            (element) =>
                element.name.toLowerCase().contains(value.toLowerCase()),
          )
          .toList();
      state = AsyncData(current.copyWith(
        products: filtered,
        loading: false,
      ));
    });
  }
}
