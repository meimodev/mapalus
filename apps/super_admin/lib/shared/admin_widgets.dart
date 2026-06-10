import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'admin_theme.dart';

/// Surface card — the console's panel primitive.
class AdminCard extends StatelessWidget {
  const AdminCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(AdminSpace.x5),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        borderRadius: BorderRadius.circular(AdminRadius.lg),
        border: Border.all(color: BaseColor.border),
      ),
      child: child,
    );
  }
}

enum AdminButtonVariant { primary, secondary, danger }

class AdminButton extends StatelessWidget {
  const AdminButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AdminButtonVariant.primary,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final AdminButtonVariant variant;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (variant) {
      AdminButtonVariant.primary => (BaseColor.brand, BaseColor.onBrand, null),
      AdminButtonVariant.secondary => (
        BaseColor.surfaceAlt,
        BaseColor.inkHi,
        BaseColor.border,
      ),
      AdminButtonVariant.danger => (
        BaseColor.dangerSoft,
        BaseColor.danger,
        null,
      ),
    };
    return Material(
      color: onPressed == null ? BaseColor.surfaceAlt : bg,
      borderRadius: BorderRadius.circular(AdminRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AdminRadius.md),
        onTap: onPressed,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: AdminSpace.x5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AdminRadius.md),
            border: border == null ? null : Border.all(color: border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: AdminSpace.x2),
              ],
              Text(
                label,
                style: AdminType.bodyStrong.copyWith(
                  color: onPressed == null ? BaseColor.inkDim : fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminTextField extends StatelessWidget {
  const AdminTextField({
    super.key,
    required this.controller,
    required this.label,
    this.obscure = false,
    this.keyboardType,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final bool obscure;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AdminType.label),
        const SizedBox(height: AdminSpace.x2),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          onSubmitted: onSubmitted,
          style: AdminType.body,
          decoration: InputDecoration(
            filled: true,
            fillColor: BaseColor.surfaceAlt,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AdminSpace.x4,
              vertical: AdminSpace.x3,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AdminRadius.md),
              borderSide: const BorderSide(color: BaseColor.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AdminRadius.md),
              borderSide: const BorderSide(color: BaseColor.brand),
            ),
          ),
        ),
      ],
    );
  }
}

/// Empty / placeholder state used by stub screens and empty queues.
class AdminEmptyState extends StatelessWidget {
  const AdminEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: BaseColor.inkDim),
          const SizedBox(height: AdminSpace.x3),
          Text(title, style: AdminType.h2),
          if (subtitle != null) ...[
            const SizedBox(height: AdminSpace.x2),
            Text(
              subtitle!,
              style: AdminType.small,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
