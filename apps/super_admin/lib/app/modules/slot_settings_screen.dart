import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';

/// Slot pengantaran — the admin kill-switch over each Waktu pengantaran slot's
/// *Aktif* flag. See CONTEXT.md "Waktu pengantaran" and ADR-0001.
class SlotSettingsScreen extends ConsumerStatefulWidget {
  const SlotSettingsScreen({super.key});

  @override
  ConsumerState<SlotSettingsScreen> createState() => _SlotSettingsScreenState();
}

class _SlotSettingsScreenState extends ConsumerState<SlotSettingsScreen> {
  DeliveryTimeConfig? _config;
  String? _error;
  String? _saving; // slot name currently being written

  static const _labels = <DeliveryTimeName, String>{
    DeliveryTimeName.now: 'Antar sekarang',
    DeliveryTimeName.morning: 'Pagi',
    DeliveryTimeName.noon: 'Siang',
    DeliveryTimeName.afternoon: 'Sore',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final config = await ref.read(appRepoProvider).getDeliveryTimeConfig();
      if (mounted) setState(() => _config = config);
    } catch (e) {
      if (mounted) setState(() => _error = AppException.messageOf(e));
    }
  }

  Future<void> _toggle(DeliverySlotConfig slot, bool enabled) async {
    setState(() => _saving = slot.name.name);
    await tryOrTell(context, () async {
      _config = await ref
          .read(appRepoProvider)
          .setSlotEnabled(slot.name, enabled);
    });
    if (mounted) setState(() => _saving = null);
  }

  @override
  Widget build(BuildContext context) {
    final config = _config;
    if (config == null) {
      return Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, style: context.adminText.body),
                  const SizedBox(height: AdminSpace.x4),
                  AdminButton(label: 'Coba lagi', onPressed: _load),
                ],
              ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(AdminSpace.x6),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: AdminCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Slot pengantaran', style: context.adminText.h2),
                const SizedBox(height: AdminSpace.x1),
                Text(
                  'Matikan untuk menonaktifkan slot. Slot nonaktif tidak '
                  'pernah ditawarkan ke konsumen.',
                  style: context.adminText.small,
                ),
                const SizedBox(height: AdminSpace.x4),
                for (final slot in config.slots) ...[
                  _SlotRow(
                    label: _labels[slot.name] ?? slot.name.name,
                    enabled: slot.enabled,
                    busy: _saving == slot.name.name,
                    onChanged: (v) => _toggle(slot, v),
                  ),
                  if (slot != config.slots.last)
                    Divider(height: 1, color: context.colors.border),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.label,
    required this.enabled,
    required this.busy,
    required this.onChanged,
  });

  final String label;
  final bool enabled;
  final bool busy;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AdminSpace.x3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: context.adminText.body.copyWith(
                color: enabled ? context.colors.inkHi : context.colors.inkLo,
              ),
            ),
          ),
          Text(
            enabled ? 'Aktif' : 'Nonaktif',
            style: context.adminText.small.copyWith(
              color: enabled ? context.colors.success : context.colors.inkLo,
            ),
          ),
          const SizedBox(width: AdminSpace.x3),
          if (busy)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Switch(
              value: enabled,
              activeThumbColor: context.colors.brand,
              onChanged: onChanged,
            ),
        ],
      ),
    );
  }
}
