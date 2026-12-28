// Menus, switches and grouped rows used all over NearPC, see near_ui.dart.

import 'package:flutter/material.dart';

import 'near_ui.dart';

class NearMenuItem {
  final String label;
  final VoidCallback? onTap;
  final NearIcons? icon;
  final bool checked;
  final bool danger;

  /// Draws a line above.
  final bool divided;
  const NearMenuItem(this.label, this.onTap,
      {this.icon,
      this.checked = false,
      this.danger = false,
      this.divided = false});
}

/// The one menu of the app. Opens under [anchor], or at the pointer when it is
/// empty, and stays inside the window.
Future<void> showNearMenu(
    BuildContext context, Rect anchor, List<NearMenuItem> items,
    {bool alignRight = false, double minWidth = 200}) async {
  final overlay = Overlay.of(context, rootOverlay: true)
      .context
      .findRenderObject() as RenderBox;
  final anyIcon = items.any((e) => e.icon != null);
  final anyCheck = items.any((e) => e.checked);
  final chosen = await showMenu<NearMenuItem>(
    context: context,
    useRootNavigator: true,
    color: const Color(0xFF163A8C),
    elevation: 12,
    constraints: BoxConstraints(
        minWidth: minWidth, maxWidth: minWidth > 320 ? minWidth : 320),
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0x47FFFFFF))),
    // Equal insets would centre the menu, so leave room on one side only.
    position: RelativeRect.fromLTRB(
        alignRight ? anchor.right - 1 : anchor.left,
        anchor.bottom + (anchor.isEmpty ? 0 : 6),
        alignRight
            ? overlay.size.width - anchor.right
            : overlay.size.width - anchor.left,
        0),
    items: [
      for (final e in items) ...[
        if (e.divided)
          const PopupMenuDivider(height: 9) as PopupMenuEntry<NearMenuItem>,
        PopupMenuItem<NearMenuItem>(
          value: e,
          enabled: e.onTap != null,
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(children: [
            if (anyIcon) ...[
              SizedBox(
                  width: 18,
                  child: e.icon == null
                      ? null
                      : NearIcon(e.icon!,
                          size: 17,
                          color:
                              e.danger ? const Color(0xFFFFA39E) : Near.sky)),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(e.label,
                  overflow: TextOverflow.ellipsis,
                  style: Near.style(14,
                      weight: e.checked ? FontWeight.w600 : FontWeight.w500,
                      color:
                          e.danger ? const Color(0xFFFFB8B4) : Colors.white)),
            ),
            if (anyCheck) ...[
              const SizedBox(width: 12),
              SizedBox(
                  width: 16,
                  child: e.checked
                      ? const NearIcon(NearIcons.check, size: 16)
                      : null),
            ],
          ]),
        ),
      ]
    ],
  );
  chosen?.onTap?.call();
}

/// Where a widget is on the screen, to open a menu under it.
Rect nearRectOf(BuildContext context) {
  final b = context.findRenderObject() as RenderBox;
  return b.localToGlobal(Offset.zero) & b.size;
}

class NearSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  const NearSwitch({Key? key, required this.value, required this.onChanged})
      : super(key: key);

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: value,
        child: Opacity(
          opacity: onChanged == null ? .45 : 1,
          child: InkWell(
            onTap: onChanged == null ? null : () => onChanged!(!value),
            borderRadius: BorderRadius.circular(11),
            hoverColor: Colors.transparent,
            focusColor: const Color(0x3DFFFFFF),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 38,
              height: 22,
              padding: const EdgeInsets.all(2),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: value ? Near.blue : const Color(0x33FFFFFF),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Container(
                width: 18,
                height: 18,
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle),
              ),
            ),
          ),
        ),
      );
}

/// A small button inside a row or a dialog.
class NearSmallButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const NearSmallButton(this.label, this.onTap, {Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? .45 : 1,
        child: NearTap(
          onTap: onTap,
          color: Near.control,
          radius: BorderRadius.circular(8),
          child: Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              widthFactor: 1,
              child: Text(label,
                  maxLines: 1, style: Near.style(13, weight: FontWeight.w600)),
            ),
          ),
        ),
      );
}

/// A pop-up button: shows the choice, lists the others when clicked.
class NearSelect<T> extends StatelessWidget {
  final Map<T, String> items;
  final T? value;
  final ValueChanged<T>? onChanged;
  final double maxWidth;

  /// Takes all the width it gets, as a text field does.
  final bool expand;

  const NearSelect({
    Key? key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.maxWidth = 230,
    this.expand = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onChanged == null ? .45 : 1,
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: expand ? double.infinity : maxWidth),
          child: Builder(
            builder: (context) => NearTap(
              onTap: onChanged == null
                  ? null
                  : () => showNearMenu(
                        context,
                        nearRectOf(context),
                        [
                          for (final e in items.entries)
                            NearMenuItem(e.value, () {
                              if (e.key != value) onChanged!(e.key);
                            }, checked: e.key == value)
                        ],
                        alignRight: !expand,
                        minWidth: nearRectOf(context).width < 160
                            ? 160
                            : nearRectOf(context).width,
                      ),
              color: Near.control,
              radius: BorderRadius.circular(8),
              child: Container(
                height: expand ? 38 : 30,
                padding: const EdgeInsets.only(left: 12, right: 8),
                child: Row(
                  mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                  children: [
                    Flexible(
                      fit: expand ? FlexFit.tight : FlexFit.loose,
                      child: Text(items[value] ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Near.style(13, weight: FontWeight.w500)),
                    ),
                    const SizedBox(width: 6),
                    const NearIcon(NearIcons.chevronUpDown,
                        size: 15, color: Near.text3),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

/// Rows that belong together on one sheet of glass, with a title above.
class NearGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? action;
  const NearGroup(
      {Key? key, this.title = '', required this.children, this.action})
      : super(key: key);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: Row(children: [
                  Expanded(
                    child: Text(title,
                        style: Near.style(13,
                            weight: FontWeight.w600, color: Near.text3)),
                  ),
                  if (action != null) action!,
                ]),
              ),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0x14FFFFFF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x24FFFFFF)),
              ),
              // Every row draws a line on top; this hides the first one, which
              // is not always the first child because some are hidden.
              child: ClipRect(
                child: Transform.translate(
                  offset: const Offset(0, -1),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children),
                ),
              ),
            ),
          ],
        ),
      );
}

/// A label, an optional explanation, and a control on the right.
class NearRow extends StatelessWidget {
  final String label;
  final String? note;
  final Widget? trailing;
  final Widget? leading;
  final VoidCallback? onTap;
  final bool enabled;

  /// Belongs to the row above it.
  final bool sub;

  const NearRow({
    Key? key,
    required this.label,
    this.note,
    this.trailing,
    this.leading,
    this.onTap,
    this.enabled = true,
    this.sub = false,
  }) : super(key: key);

  /// A row that is switched on and off.
  NearRow.toggle({
    Key? key,
    required this.label,
    this.note,
    required bool value,
    required ValueChanged<bool>? onChanged,
    this.leading,
    this.sub = false,
  })  : trailing = NearSwitch(value: value, onChanged: onChanged),
        onTap = onChanged == null ? null : (() => onChanged(!value)),
        enabled = onChanged != null,
        super(key: key);

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: enabled ? onTap : null,
        hoverColor: const Color(0x0FFFFFFF),
        focusColor: const Color(0x1FFFFFFF),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Container(
          decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0x1AFFFFFF)))),
          constraints: const BoxConstraints(minHeight: 45),
          padding: EdgeInsets.fromLTRB(sub ? 32 : 16, 8, 14, 8),
          child: Row(children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label,
                      style: Near.style(14,
                          weight: FontWeight.w500,
                          color: enabled ? Colors.white : Near.text3)),
                  if (note != null && note!.isNotEmpty)
                    Text(note!, style: Near.style(12.5, color: Near.text3)),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 16), trailing!],
          ]),
        ),
      );
}
