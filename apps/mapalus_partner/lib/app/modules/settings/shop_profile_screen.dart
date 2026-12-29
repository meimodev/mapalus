import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/products/product_detail_screen.dart';
import 'package:mapalus_partner/app/modules/settings/settings_controller.dart';
import 'package:mapalus_partner/app/modules/settings/settings_state.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

extension ShopPoint on Partner {
  /// Where the ongkir is measured from, or null while it is not set; (0,0) counts as not set.
  /// See docs/adr/0010-partner-map-point-ongkir-origin.md.
  Location? get point => switch (location) {
    final at? when at.latitude != 0 || at.longitude != 0 => at,
    _ => null,
  };
}

/// The shop as customers see it: its photo, name, address and point on the map.
class ShopProfileScreen extends ConsumerWidget {
  const ShopProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    backgroundColor: context.colors.canvas,
    appBar: const MAppBar(title: 'Profil toko'),
    body: ref
        .watch(settingsControllerProvider)
        .when(
          data: _Form.new,
          loading: () => const Center(child: MLoading()),
          error: (error, _) => Center(
            child: MEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Gagal memuat data',
              subtitle: AppException.messageOf(error),
              actionLabel: 'Coba lagi',
              onAction: () => ref.invalidate(settingsControllerProvider),
            ),
          ),
        ),
  );
}

class _Form extends ConsumerStatefulWidget {
  const _Form(this.state);

  final PartnerSettingsState state;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  Partner get _shop => widget.state.partner!;

  late final _name = TextEditingController(text: _shop.name);
  late final _place = TextEditingController(text: _shop.location?.place);
  late Location? _point = _shop.point;

  @override
  void dispose() {
    _name.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _pickPoint() async {
    final picked = await Navigator.of(context).push<Location>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          initialLocation: _point?.copyWith(place: _place.text.trim()),
        ),
      ),
    );
    // Only the point: the address is the one the shop typed.
    if (picked != null && mounted) setState(() => _point = picked);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    await ref
        .read(settingsControllerProvider.notifier)
        .save(
          name: _name.text.trim(),
          place: _place.text.trim(),
          latitude: _point?.latitude ?? 0,
          longitude: _point?.longitude ?? 0,
        );
    if (!mounted) return;
    final state = ref.read(settingsControllerProvider).value;
    if (state?.isSaving == false && state?.errorMessage == null) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final PartnerSettingsState(:isSaving, :isUploadingImage, :errorMessage) =
        widget.state;
    final busy = isSaving || isUploadingImage;
    return Column(
      children: [
        Expanded(
          child: AbsorbPointer(
            absorbing: busy,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      PhotoField(
                        url: _shop.image,
                        icon: Icons.storefront_rounded,
                        onPicked: ref
                            .read(settingsControllerProvider.notifier)
                            .uploadImage,
                      ),
                      if (isUploadingImage) const MLoading(),
                    ],
                  ),
                  Gap.h24,
                  MField(
                    label: 'Nama toko',
                    controller: _name,
                    textInputAction: TextInputAction.next,
                  ),
                  Gap.h16,
                  MField(
                    label: 'Alamat toko',
                    placeholder: 'Nama jalan dan patokan',
                    controller: _place,
                    multiline: true,
                    minLines: 2,
                  ),
                  Gap.h16,
                  ProfilGroup(
                    children: [
                      ProfilRow(
                        icon: Icons.location_on_rounded,
                        label: 'Titik di peta',
                        detail: _point == null
                            ? 'Belum diatur, perlu untuk menghitung ongkir'
                            : 'Ongkir dihitung dari sini',
                        trailing: Text(
                          _point == null ? 'Pilih' : 'Ubah',
                          style: context.text.bodyStrong.copyWith(
                            color: context.colors.brandInk,
                          ),
                        ),
                        onTap: _pickPoint,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        ProductActionBar(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (errorMessage != null) ...[
                Text(
                  errorMessage,
                  textAlign: TextAlign.center,
                  style: context.text.small.copyWith(
                    color: context.colors.danger,
                  ),
                ),
                Gap.h12,
              ],
              MButton(
                label: 'Simpan perubahan',
                size: MButtonSize.lg,
                full: true,
                loading: isSaving,
                onPressed: busy ? null : _save,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
