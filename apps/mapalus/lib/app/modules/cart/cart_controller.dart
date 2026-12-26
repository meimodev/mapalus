import 'dart:async';

import 'package:mapalus/app/modules/cart/cart_state.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cart_controller.g.dart';

@riverpod
class CartNotifier extends _$CartNotifier {
  StreamSubscription<List<ProductOrder>?>? _streamLocalProductOrders;

  @override
  CartState build() {
    ref.onDispose(() {
      _streamLocalProductOrders?.cancel();
    });

    _init();
    return const CartState();
  }

  void _init() async {
    final orderRepo = ref.read(orderRepoProvider);
    final stream = orderRepo.exposeLocalProductOrders();
    _streamLocalProductOrders = stream.listen((data) async {
      if (data != null) {
        if (data.isEmpty) {
          orderRepo.updateLocalNote('');
        }
        _calculateInfo(data);
      }
    });

    final initOrders = await orderRepo.readLocalProductOrders();
    orderRepo.updateLocalProductOrders(initOrders);

    final note = await orderRepo.readLocalNote();
    state = state.copyWith(note: note);
  }

  void _calculateInfo(List<ProductOrder> orders) {
    int count = 0;
    double weight = 0;
    double price = 0;

    for (var element in orders) {
      count++;
      weight += element.quantity * element.product.weight;
      price += lineTotal(element.quantity, element.product.price);
    }
    state = state.copyWith(
      productOrders: orders,
      count: '$count Produk ',
      weight: weight > 0 ? weight.toKilogram() : '-',
      price: price.formatNumberToCurrency(),
      // A discount on zero products is meaningless. The note also clears itself (see [_init] stream).
      voucher: orders.isEmpty ? null : state.voucher,
    );
  }

  void onPressedItemDelete(ProductOrder productOrder) {
    final orderRepo = ref.read(orderRepoProvider);
    final newOrders = List.of(state.productOrders);
    newOrders.remove(productOrder);
    orderRepo.updateLocalProductOrders(newOrders);
    _calculateInfo(newOrders);
  }

  /// Re-inserts [productOrder] at [index], restoring the position lost on
  /// delete. Used by the cart "Urungkan" (undo) action. When [restoreVoucher]
  /// is given, the voucher dropped by the emptying delete is reinstated.
  void insertProductAt(
    ProductOrder productOrder,
    int index, {
    Voucher? restoreVoucher,
  }) {
    final orderRepo = ref.read(orderRepoProvider);
    final newOrders = List.of(state.productOrders);
    final at = index.clamp(0, newOrders.length);
    newOrders.insert(at, productOrder);
    orderRepo.updateLocalProductOrders(newOrders);
    if (restoreVoucher != null) {
      state = state.copyWith(voucher: restoreVoucher);
    }
    _calculateInfo(newOrders);
  }

  void onChangedNote(String note) {
    ref.read(orderRepoProvider).updateLocalNote(note);
    state = state.copyWith(note: note);
  }

  void onChangedQuantity(ProductOrder altered) {
    final orderRepo = ref.read(orderRepoProvider);
    final updated = state.productOrders.map((element) {
      if (element.product.id == altered.product.id) {
        return altered;
      }
      return element;
    }).toList();
    orderRepo.updateLocalProductOrders(updated);
    _calculateInfo(updated);
  }

  /// Resolves [code] to a [Voucher] (fraction model) and stores it on the cart.
  /// Returns `null` on success, or a human-readable error when the code is
  /// unknown or takes nothing off this basket — never applies a silent discount.
  Future<String?> applyVoucherCode(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return 'Masukkan kode voucher';
    try {
      final voucher = await ref.read(voucherRepoProvider).redeem(trimmed);
      if (voucher == null) return 'Kode voucher tidak valid';
      if (state.productPrice < voucher.minimumOrder) {
        return 'Minimal belanja ${voucher.minimumOrder.formatNumberToCurrency()}';
      }
      state = state.copyWith(voucher: voucher);
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }

  void removeVoucher() {
    state = state.copyWith(voucher: null);
  }

  /// Starts a new basket. Laundry always does: it has no Keranjang step to review the last one.
  /// Screens ask first, with `confirmNewBasket`.
  void replaceWith(ProductOrder productOrder) {
    ref.read(orderRepoProvider).updateLocalProductOrders([productOrder]);
    onChangedNote('');
    _calculateInfo([productOrder]);
  }

  void addOrUpdateProduct(ProductOrder productOrder) {
    final orderRepo = ref.read(orderRepoProvider);

    // Single-partner invariant (ADR-0002): a basket holds one partner's
    // products. Adding a product from a different partner replaces the cart,
    // and a new basket never keeps the note written for the last one.
    if (!state.isFor(productOrder.product.partnerId) &&
        productOrder.quantity > 0) {
      replaceWith(productOrder);
      return;
    }

    final updated = List<ProductOrder>.from(state.productOrders);
    final idx = updated.indexWhere(
      (po) => po.product.id == productOrder.product.id,
    );

    if (productOrder.quantity <= 0) {
      updated.removeWhere((po) => po.product.id == productOrder.product.id);
    } else if (idx >= 0) {
      updated[idx] = productOrder;
    } else {
      updated.add(productOrder);
    }

    orderRepo.updateLocalProductOrders(updated);
    _calculateInfo(updated);
  }
}
