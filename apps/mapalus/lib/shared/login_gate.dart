import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/shared/routes.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Login gate — the boundary a **Tamu** (guest) cannot cross without signing
/// in (see ADR-0003 / CONTEXT "Gerbang masuk"). Returns `true` if the caller
/// may proceed: already signed, or signed during the prompt. On `false` the
/// caller stays put and aborts the pending intent.
Future<bool> requireLogin(
  BuildContext context,
  WidgetRef ref, {
  required String message,
}) async {
  if (ref.read(currentUserProvider) != null) return true;

  final confirmed = await _showLoginGateSheet(context, message);
  if (confirmed != true || !context.mounted) return false;

  // SigningScreen pops itself once auth lands; we then re-check and resume.
  await context.pushNamed(Routes.signing);
  return ref.read(currentUserProvider) != null;
}

/// Phone gate — an order needs a number, because the shop and the courier call it: verified by SMS, or of
/// the SIM and confirmed at a Google sign-up. The database refuses the order otherwise. Returns `true`
/// if the caller may proceed.
Future<bool> requirePhone(BuildContext context, WidgetRef ref) async {
  final Session(:account, :user) = ref.read(currentSessionProvider);
  if ((account?.phone ?? '').isNotEmpty || (user?.phone ?? '').isNotEmpty) {
    return true;
  }
  return showLinkPhoneSheet(
    context,
    reason:
        'Penjual dan kurir menghubungi nomor ini soal pesananmu. Kami kirim '
        'kode SMS untuk memastikan nomornya aktif, cukup sekali.',
  );
}

Future<bool?> _showLoginGateSheet(BuildContext context, String message) {
  return showMSheet<bool>(
    context: context,
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MSheetHeader(title: 'Masuk dulu'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w),
              child: Text(
                message,
                style: sheetContext.text.body.copyWith(
                  color: sheetContext.colors.inkLo,
                ),
              ),
            ),
            SizedBox(height: 24.h),
            MButton(
              label: 'Masuk',
              size: MButtonSize.lg,
              full: true,
              onPressed: () => Navigator.of(sheetContext).pop(true),
            ),
            SizedBox(height: 8.h),
            MButton(
              label: 'Nanti saja',
              variant: MButtonVariant.tertiary,
              size: MButtonSize.lg,
              full: true,
              onPressed: () => Navigator.of(sheetContext).pop(false),
            ),
          ],
        ),
      );
    },
  );
}
