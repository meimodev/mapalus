import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:mapalus_partner/app/modules/product_detail/product_detail_controller.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';
import 'package:mapalus_partner/main.dart';

class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = GoRouterState.of(context).extra as Product?;
    final adding = product == null;
    final asyncState = ref.watch(
      productDetailControllerProvider(adding, product),
    );
    final state = asyncState.valueOrNull;
    final notifier = ref.read(
      productDetailControllerProvider(adding, product).notifier,
    );

    return ScreenWrapper(
      padding: EdgeInsets.zero,
      child: LoadingWrapper(
        loading: state?.loading ?? true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CardNavigation(title: adding ? 'Tambah Produk' : "Edit Produk"),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: BaseSize.w24),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Gap.h24,
                    ImagePickerWidget(
                      label: "Gambar Produk",
                      imageUrl: state?.product?.image,
                      errorText: state!.errorTextImage,
                      onChangedImage: notifier.onChangedImage,
                      cameras: cameras,
                      height: BaseSize.customHeight(250),
                    ),
                    Gap.h12,
                    InputWidget.dropdown(
                      backgroundColor: BaseColor.white,
                      currentInputValue: state.product?.type?.name,
                      label: 'Tipe Produk',
                      hint: 'Tipe',
                      errorText: state.errorTextType,
                      onPressedWithResult: () async {
                        final res =
                            await showSingleSelectionDialogWidget<ProductType>(
                              context: context,
                              title: "Tipe Produk",
                              getDisplayText: (data) => data.translate,
                              items: ProductType.values,
                            );

                        if (res != null) {
                          notifier.onChangedType(res);
                        }

                        return res?.translate;
                      },
                    ),
                    Gap.h12,
                    InputWidget.text(
                      backgroundColor: BaseColor.white,
                      hint: "Nama",
                      label: "Nama",
                      errorText: state.errorTextName,
                      currentInputValue: state.product?.name,
                      onChanged: notifier.onChangedName,
                    ),
                    Gap.h12,
                    InputWidget.text(
                      backgroundColor: BaseColor.white,
                      hint: "Deskripsi",
                      label: "Deskripsi",
                      currentInputValue: state.product?.description,
                      errorText: state.errorTextDescription,
                      onChanged: notifier.onChangedDescription,
                    ),
                    Gap.h12,
                    InputWidget.text(
                      backgroundColor: BaseColor.white,
                      hint: "Harga",
                      label: "Harga",
                      textInputType: TextInputType.number,
                      errorText: state.errorTextPrice,
                      currentInputValue: state.product?.price.toStringAsFixed(
                        0,
                      ),
                      onChanged: notifier.onChangedPrice,
                    ),
                    Gap.h12,
                    InputWidget.dropdown(
                      backgroundColor: BaseColor.white,
                      currentInputValue:
                          state.product?.unit?.name.capitalizeByWord,
                      label: 'Unit',
                      hint: 'Unit',
                      errorText: state.errorTextUnit,
                      onPressedWithResult: () async {
                        final res =
                            await showSingleSelectionDialogWidget<ProductUnit>(
                              context: context,
                              title: "Unit Produk",
                              getDisplayText: (data) => data.translate,
                              items: ProductUnit.values,
                            );

                        if (res != null) {
                          notifier.onChangedUnit(res);
                        }

                        return res?.translate;
                      },
                    ),
                    Gap.h12,
                    InputWidget.text(
                      backgroundColor: BaseColor.white,
                      label: "Berat dalam gram",
                      hint: "Berat dalam gram",
                      errorText: state.errorTextWeight,
                      textInputType: TextInputType.number,
                      currentInputValue: state.product?.weight.toStringAsFixed(
                        0,
                      ),
                      onChanged: notifier.onChangedWeight,
                    ),
                    Gap.h12,
                    InputWidget.dropdown(
                      backgroundColor: BaseColor.white,
                      currentInputValue: state.product?.category,
                      label: 'Kategori',
                      hint: 'Kategori',
                      errorText: state.errorTextCategory,
                      onPressedWithResult: () async {
                        final res =
                            await showSingleSelectionDialogWidget<String>(
                              context: context,
                              title: "Kategori",
                              getDisplayText: (data) => data,
                              items: notifier.availableCategories,
                            );

                        if (res != null) {
                          notifier.onChangedCategory(res);
                        }

                        return res;
                      },
                    ),
                    Gap.h12,
                    InputWidget.dropdown(
                      backgroundColor: BaseColor.white,
                      currentInputValue: state.product?.status?.name,
                      label: 'Status',
                      hint: 'Status',
                      errorText: state.errorTextStatus,
                      onPressedWithResult: () async {
                        final res =
                            await showSingleSelectionDialogWidget<
                              ProductStatus
                            >(
                              context: context,
                              title: "Status",
                              getDisplayText: (data) => data.translate,
                              items: ProductStatus.values,
                            );

                        if (res != null) {
                          notifier.onChangedStatus(res);
                        }

                        return res?.translate;
                      },
                    ),
                    Gap.h24,
                    ButtonWidget(
                      text: "${adding ? 'Tambah' : 'Edit'} Produk",
                      padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
                      onPressed: () => notifier.onPressedSaveButton(
                        onSuccess: (adding) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "${adding ? 'Tambah' : 'Edit'} Produk Berhasil",
                              ),
                            ),
                          );
                          context.pop(state.product);
                        },
                        onNotValid: () =>
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Input belum valid"),
                              ),
                            ),
                      ),
                    ),
                    Gap.h24,
                    adding
                        ? const SizedBox()
                        : ButtonWidget(
                            padding: EdgeInsets.symmetric(
                              vertical: BaseSize.h12,
                            ),
                            text: "Hapus Produk",
                            backgroundColor: BaseColor.negative,
                            textColor: BaseColor.white,
                            onPressed: () async {
                              final proceed =
                                  await showSimpleConfirmationDialogWidget(
                                    context: context,
                                    action: "Hapus Produk",
                                    onPressedPositive: () {},
                                  );

                              if (proceed != null && proceed) {
                                notifier.onPressedDelete();
                              }
                            },
                          ),
                    Gap.h24,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
