import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/api.dart';

export 'package:material_ui/material_ui.dart';

export '../../core/i18n.dart';
export '../../core/theme.dart';

const gutter = 20.0;

Future<T?> push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

String errorText(Object e) => switch (e) {
  ApiException(:final message, :final params) => message.trp(params),
  _ => 'Kutilmagan xato. Qayta urinib koʻring'.tr,
};

void toast(BuildContext context, String text) {
  final c = context.c;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text, style: context.t.bodyMedium?.copyWith(color: c.bg)),
        backgroundColor: c.ink,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        margin: const EdgeInsets.fromLTRB(gutter, 0, gutter, 88),
        shape: RoundedRectangleBorder(borderRadius: leaf(18)),
        duration: const Duration(seconds: 3),
      ),
    );
}

/// Asosiy tugma. Bir ekranda bitta boʻladi.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, this.onTap, this.busy = false});
  final String label;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final on = onTap != null || busy;
    return Semantics(
      button: true,
      enabled: onTap != null && !busy,
      child: Material(
        color: on ? c.gold : c.raised,
        borderRadius: leaf(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy || onTap == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onTap!();
                },
          child: SizedBox(
            height: 56,
            width: double.infinity,
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: JohaColors.night),
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.t.labelLarge?.copyWith(
                          color: on ? JohaColors.night : c.ink2,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class QuietButton extends StatelessWidget {
  const QuietButton(this.label, {super.key, this.onTap, this.icon, this.danger = false});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final ink = danger ? c.bad : c.ink;
    return Semantics(
      button: true,
      child: Material(
        color: c.raised,
        borderRadius: leaf(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20, color: ink),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: context.t.labelLarge?.copyWith(color: ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sahifa skeleti: sarlavha, aylanadigan tana, pastda yopishgan tugma.
class Screen extends StatelessWidget {
  const Screen({
    super.key,
    this.title,
    required this.children,
    this.bottom,
    this.actions,
    this.padding = const EdgeInsets.fromLTRB(gutter, 8, gutter, 24),
    this.onRefresh,
  });
  final String? title;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;
  final EdgeInsets padding;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    Widget list = ListView(
      padding: padding,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: children,
    );
    if (onRefresh != null) {
      list = RefreshIndicator(
        onRefresh: onRefresh!,
        color: context.c.goldInk,
        backgroundColor: context.c.raised,
        child: list,
      );
    }
    return Scaffold(
      appBar: AppBar(title: title == null ? null : Text(title!), actions: actions),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(child: list),
            if (bottom != null)
              Padding(padding: const EdgeInsets.fromLTRB(gutter, 8, gutter, 16), child: bottom),
          ],
        ),
      ),
    );
  }
}

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key, this.action, this.onAction, this.top = 28});
  final String text;
  final String? action;
  final VoidCallback? onAction;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Semantics(header: true, child: Text(text, style: context.t.titleLarge)),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: context.c.goldInk,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(48, 44),
            ),
            child: Text(action!, style: context.t.labelMedium?.copyWith(color: context.c.goldInk)),
          ),
      ],
    ),
  );
}

/// Qatorlar guruhi: bitta yuza, orasida ingichka chiziq.
class Group extends StatelessWidget {
  const Group({super.key, required this.children, this.inset = 68});
  final List<Widget> children;
  final double inset;

  @override
  Widget build(BuildContext context) => Material(
    color: context.c.surface,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) Divider(indent: inset),
          children[i],
        ],
      ],
    ),
  );
}

class Line extends StatelessWidget {
  const Line({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.onTap,
    this.chevron = false,
    this.danger = false,
  });
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool chevron;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final lead = leading ?? (icon == null ? null : LeafIcon(icon!, danger: danger));
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              if (lead != null) ...[lead, const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.t.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                        height: 1.25,
                        color: danger ? c.bad : null,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.t.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 12), trailing!],
              if (chevron) Icon(Icons.chevron_right_rounded, color: c.ink2, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

class LeafIcon extends StatelessWidget {
  const LeafIcon(this.icon, {super.key, this.size = 42, this.danger = false, this.filled = false});
  final IconData icon;
  final double size;
  final bool danger;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: filled ? c.gold : c.raised, borderRadius: leaf(size * .36)),
      child: Icon(
        icon,
        size: size * .52,
        color: filled ? JohaColors.night : (danger ? c.bad : c.goldInk),
      ),
    );
  }
}

/// Sarlavhasi ustida, xatosi ostida turadigan kiritish maydoni.
class Field extends StatelessWidget {
  const Field({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.error,
    this.helper,
    this.prefix,
    this.suffix,
    this.keyboard = TextInputType.text,
    this.formatters,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.caps = TextCapitalization.none,
    this.maxLength,
    this.big = false,
    this.focusNode,
    this.action,
  });
  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? error;
  final String? helper;
  final String? prefix;
  final Widget? suffix;
  final TextInputType keyboard;
  final List<TextInputFormatter>? formatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final TextCapitalization caps;
  final int? maxLength;
  final bool big;
  final FocusNode? focusNode;
  final TextInputAction? action;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final style = big ? wide(24, color: c.ink) : context.t.bodyLarge!;
    OutlineInputBorder border(Color color, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: w),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Text(label, style: context.t.labelMedium?.copyWith(color: c.ink2)),
          ),
          const SizedBox(height: 8),
          Semantics(
            container: true,
            label: label,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: autofocus,
              keyboardType: keyboard,
              inputFormatters: formatters,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              textInputAction: action,
              textCapitalization: caps,
              maxLength: maxLength,
              autocorrect: false,
              enableSuggestions: false,
              style: style,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: style.copyWith(color: c.ink2.withValues(alpha: .55)),
                prefixIcon: prefix == null
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(left: 18, right: 8),
                        child: Text(prefix!, style: style.copyWith(color: c.ink2)),
                      ),
                prefixIconConstraints: const BoxConstraints(),
                suffixIcon: suffix,
                suffixIconConstraints: const BoxConstraints(minWidth: 48),
                counterText: '',
                filled: true,
                fillColor: c.surface,
                contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: big ? 20 : 17),
                border: border(c.line),
                enabledBorder: border(error == null ? c.line : c.bad),
                focusedBorder: border(error == null ? c.goldInk : c.bad, 1.6),
              ),
            ),
          ),
          if (error != null || helper != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: error != null,
                child: Text(
                  error ?? helper!,
                  style: context.t.bodySmall?.copyWith(color: error != null ? c.bad : c.ink2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ChoiceTag extends StatelessWidget {
  const ChoiceTag(this.label, {super.key, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.gold : c.raised,
        borderRadius: leaf(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: Text(
              label,
              style: context.t.labelMedium?.copyWith(
                color: selected ? JohaColors.night : c.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TagRow extends StatelessWidget {
  const TagRow({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, i) => Center(child: children[i]),
    ),
  );
}

/// Boʻsh ekran: nima yoʻqligi va nima qilish mumkinligi.
class Empty extends StatelessWidget {
  const Empty({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        LeafIcon(icon, size: 64),
        const SizedBox(height: 18),
        Text(title, style: context.t.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Text(body, style: context.t.bodySmall, textAlign: TextAlign.center),
        ),
        if (action != null) ...[const SizedBox(height: 20), action!],
      ],
    ),
  );
}

/// Muhim izoh: chap tomonida belgi, fon ochroq.
class Note extends StatelessWidget {
  const Note(this.text, {super.key, this.icon = Icons.info_outline_rounded});
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: context.c.raised, borderRadius: BorderRadius.circular(16)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: context.c.goldInk),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: context.t.bodyMedium)),
      ],
    ),
  );
}

class Meter extends StatelessWidget {
  const Meter(this.value, {super.key, this.height = 6});
  final double value;
  final double height;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height),
    child: LinearProgressIndicator(
      value: value.clamp(0, 1).toDouble(),
      minHeight: height,
      backgroundColor: context.c.raised,
      color: context.c.gold,
    ),
  );
}

Future<T?> sheet<T>(BuildContext context, String title, Widget Function(BuildContext) body) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(gutter, 24, gutter, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: ctx.t.titleLarge),
                const SizedBox(height: 16),
                body(ctx),
              ],
            ),
          ),
        ),
      ),
    );

/// Qaytarib boʻlmaydigan amaldan oldin soʻraydi.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool danger = true,
}) async =>
    await sheet<bool>(
      context,
      title,
      (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(body, style: ctx.t.bodyMedium?.copyWith(color: ctx.c.ink2)),
          const SizedBox(height: 22),
          danger
              ? QuietButton(action, danger: true, onTap: () => Navigator.pop(ctx, true))
              : PrimaryButton(action, onTap: () => Navigator.pop(ctx, true)),
          const SizedBox(height: 10),
          QuietButton('Bekor qilish'.tr, onTap: () => Navigator.pop(ctx, false)),
        ],
      ),
    ) ??
    false;
