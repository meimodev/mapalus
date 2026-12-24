import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'products_controller.g.dart';

@riverpod
Stream<List<Product>> products(Ref ref) {
  final partnerId = ref.watch(
    currentUserProvider.select((user) => user?.partnerId),
  );
  if (partnerId == null) return Stream.value(const []);
  return ref
      .watch(productRepoProvider)
      .readProductsStream(GetProductRequest(partnerId: partnerId));
}
