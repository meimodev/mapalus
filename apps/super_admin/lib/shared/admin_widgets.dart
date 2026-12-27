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
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(AdminRadius.lg),
        border: Border.all(color: context.colors.border),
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
      AdminButtonVariant.primary => (
        context.colors.brand,
        context.colors.onBrand,
        null,
      ),
      AdminButtonVariant.secondary => (
        context.colors.surfaceAlt,
        context.colors.inkHi,
        context.colors.border,
      ),
      AdminButtonVariant.danger => (
        context.colors.dangerSoft,
        context.colors.danger,
        null,
      ),
    };
    return Material(
      color: onPressed == null ? context.colors.surfaceAlt : bg,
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
                style: context.adminText.bodyStrong.copyWith(
                  color: onPressed == null ? context.colors.inkDim : fg,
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
        Text(label, style: context.adminText.label),
        const SizedBox(height: AdminSpace.x2),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          onSubmitted: onSubmitted,
          style: context.adminText.body,
          decoration: InputDecoration(
            filled: true,
            fillColor: context.colors.surfaceAlt,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AdminSpace.x4,
              vertical: AdminSpace.x3,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AdminRadius.md),
              borderSide: BorderSide(color: context.colors.fieldBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AdminRadius.md),
              borderSide: BorderSide(color: context.colors.brandInk),
            ),
          ),
        ),
      ],
    );
  }
}

/// One segment of an [AdminSegmented]. [count], when non-null, renders a trailing
/// pill — used by the Antrean tab to surface the pending queue size.
class AdminSegment {
  const AdminSegment(this.label, {this.count});
  final String label;
  final int? count;
}

/// Pill segmented control — the console's view switcher (e.g. Antrean | Riwayat).
/// Active segment is filled with [context.colors.brandSoft]; per `nav-state-active`
/// the selection is carried by colour *and* weight, not colour alone.
class AdminSegmented extends StatelessWidget {
  const AdminSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<AdminSegment> segments;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AdminSpace.x1),
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(AdminRadius.md),
        border: Border.all(color: context.colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < segments.length; i++)
            _Segment(
              segment: segments[i],
              active: i == selected,
              onTap: () => onChanged(i),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.segment,
    required this.active,
    required this.onTap,
  });

  final AdminSegment segment;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? context.colors.brandSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(AdminRadius.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AdminRadius.sm),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AdminSpace.x4,
            vertical: AdminSpace.x2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                segment.label,
                style: context.adminText.bodyStrong.copyWith(
                  color: active
                      ? context.colors.brandInk
                      : context.colors.inkLo,
                ),
              ),
              if (segment.count != null) ...[
                const SizedBox(width: AdminSpace.x2),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AdminSpace.x2,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: active
                        ? context.colors.brand
                        : context.colors.surfaceHi,
                    borderRadius: BorderRadius.circular(AdminRadius.sm),
                  ),
                  child: Text(
                    '${segment.count}',
                    style: context.adminText.label.copyWith(
                      color: active
                          ? context.colors.onBrand
                          : context.colors.inkLo,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Soft-filled status pill. Per `color-not-only`, status is carried by an icon
/// and text label, never colour alone.
class AdminStatusBadge extends StatelessWidget {
  const AdminStatusBadge({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.soft,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AdminSpace.x3,
        vertical: AdminSpace.x1,
      ),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(AdminRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AdminSpace.x2),
          Text(label, style: context.adminText.label.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// One label and value of a detail panel; an unknown value reads as a dash.
class AdminField extends StatelessWidget {
  const AdminField({super.key, required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AdminSpace.x3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: context.adminText.label),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: context.adminText.body,
            ),
          ),
        ],
      ),
    );
  }
}

/// A column spec for [AdminTable]: a header [label] and a [flex] weight.
class AdminColumn {
  const AdminColumn(this.label, {this.flex = 1});
  final String label;
  final int flex;
}

/// Lightweight read-only data table for the console. Fixed header, flex columns,
/// zebra-free rows with a hover highlight. Scrolls vertically; intended for the
/// admin-scale datasets the console deals in (tens of rows), not virtualized.
class AdminTable extends StatelessWidget {
  const AdminTable({super.key, required this.columns, required this.rows});

  final List<AdminColumn> columns;

  /// One entry per row; each inner list has exactly [columns].length cells.
  final List<List<Widget>> rows;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AdminSpace.x4,
              vertical: AdminSpace.x3,
            ),
            child: Row(
              children: [
                for (final col in columns)
                  Expanded(
                    flex: col.flex,
                    child: Text(col.label, style: context.adminText.label),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: context.colors.border),
          // Body
          Expanded(
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: context.colors.border),
              itemBuilder: (_, r) =>
                  _TableRow(cells: rows[r], columns: columns),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableRow extends StatefulWidget {
  const _TableRow({required this.cells, required this.columns});
  final List<Widget> cells;
  final List<AdminColumn> columns;

  @override
  State<_TableRow> createState() => _TableRowState();
}

class _TableRowState extends State<_TableRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Container(
        color: _hover ? context.colors.surfaceAlt : Colors.transparent,
        padding: const EdgeInsets.symmetric(
          horizontal: AdminSpace.x4,
          vertical: AdminSpace.x3,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.cells.length; i++)
              Expanded(flex: widget.columns[i].flex, child: widget.cells[i]),
          ],
        ),
      ),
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
          Icon(icon, size: 40, color: context.colors.inkDim),
          const SizedBox(height: AdminSpace.x3),
          Text(title, style: context.adminText.h2),
          if (subtitle != null) ...[
            const SizedBox(height: AdminSpace.x2),
            Text(
              subtitle!,
              style: context.adminText.small,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
