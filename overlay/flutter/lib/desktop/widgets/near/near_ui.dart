// NearPC's look: deep blue and white, glass surfaces, macOS-like controls.
// Everything here only draws. It takes values and callbacks, never app state.

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class Near {
  Near._();

  static const font = 'Inter';

  static const navy = Color(0xFF0A2463);
  static const deep = Color(0xFF061539);
  static const night = Color(0xFF0B2A74);
  static const blue = Color(0xFF2F6BFF);
  static const royal = Color(0xFF1B4FD0);
  static const sky = Color(0xFF9CC2FF);

  static const text2 = Color(0xFFDCE7FF);
  static const text3 = Color(0xFFC3D3F7);

  static const online = Color(0xFF2ACB42);
  static const warn = Color(0xFFFFBF2F);
  static const danger = Color(0xFFFF6159);

  static const glass = Color(0x1CFFFFFF);
  static const glassLine = Color(0x33FFFFFF);
  static const control = Color(0x24FFFFFF);

  static TextStyle style(double size,
          {FontWeight weight = FontWeight.w400, Color color = Colors.white}) =>
      TextStyle(
        fontFamily: font,
        fontSize: size,
        height: 1.4,
        fontWeight: weight,
        color: color,
        decoration: TextDecoration.none,
        fontFeatures: const [ui.FontFeature.tabularFigures()],
      );

  /// Button text. Complete on its own, because buttons animate between the
  /// styles of two themes and that needs both to be the same kind.
  static final buttonText = style(14, weight: FontWeight.w600).copyWith(
      inherit: false,
      letterSpacing: 0,
      wordSpacing: 0,
      textBaseline: TextBaseline.alphabetic);

  static const barGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF17409B), Color(0xFF0F2F7A)],
  );

  /// Surfaces that float over the remote screen. Slightly see-through but never
  /// blurred: a blur there would be recomputed on every video frame.
  static final floating = BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xF02252BA), Color(0xF00E2A70)],
    ),
    border: Border.all(color: const Color(0x61FFFFFF)),
    boxShadow: const [
      BoxShadow(
          color: Color(0x6B06153A), blurRadius: 28, offset: Offset(0, 10)),
    ],
  );
}

enum NearIcons {
  arrowRight('<path d="M5 12h14M13 6l6 6-6 6"/>'),
  monitor(
      '<rect x="3" y="4.5" width="18" height="12" rx="2"/><path d="M9 20h6"/>'),
  copy('<rect x="8.5" y="8.5" width="11" height="11" rx="2.5"/>'
      '<path d="M5 15.5V7a2.5 2.5 0 0 1 2.5-2.5H15"/>'),
  eye('<path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12z"/>'
      '<circle cx="12" cy="12" r="2.8"/>'),
  refresh('<path d="M20 11a8 8 0 1 0-2.3 6.3M20 5v6h-6"/>'),
  edit('<path d="M4 20l1-4L16.5 4.5a2 2 0 0 1 3 3L8 19z"/>'),
  settings('<path d="M4 7h9M19 7h1M4 17h1M11 17h9"/>'
      '<circle cx="16" cy="7" r="2.6"/><circle cx="8" cy="17" r="2.6"/>'),
  send('<path d="M12 16V4M7.5 8.5 12 4l4.5 4.5M4 15v3.5A1.5 1.5 0 0 0 5.5 20h13'
      'a1.5 1.5 0 0 0 1.5-1.5V15"/>'),
  sliders(
      '<path d="M5 20v-7M5 9V4M12 20v-4M12 12V4M19 20v-9M19 7V4M2.5 13h5M9.5 12h5M16.5 7.5h5"/>'),
  expand('<path d="M9 4H4v5M15 4h5v5M9 20H4v-5M15 20h5v-5"/>'),
  shrink('<path d="M4 9h5V4M20 9h-5V4M4 15h5v5M20 15h-5v5"/>'),
  chevronUp('<path d="M6 14.5l6-6 6 6"/>'),
  chevronDown('<path d="M6 9.5l6 6 6-6"/>'),
  minus('<path d="M7 12h10"/>'),
  plus('<path d="M12 6v12M6 12h12"/>'),
  close('<path d="M7 7l10 10M17 7L7 17"/>'),
  minimize('<path d="M12 4v10M8 10.5l4 4 4-4M5 19.5h14"/>'),
  more('<path d="M6 12h.01M12 12h.01M18 12h.01" stroke-width="2.8"/>'),
  grid('<rect x="4" y="4" width="6.5" height="6.5" rx="1.6"/>'
      '<rect x="13.5" y="4" width="6.5" height="6.5" rx="1.6"/>'
      '<rect x="4" y="13.5" width="6.5" height="6.5" rx="1.6"/>'
      '<rect x="13.5" y="13.5" width="6.5" height="6.5" rx="1.6"/>'),
  keyboard(
      '<rect x="2.5" y="6" width="19" height="12" rx="2.5"/><path d="M6.5 10h.01M10.200 10h.01M13.800 10h.01M17.500 10h.01M8 14h8"/>'),
  bolt('<path d="M13 3.5 5.5 13.500H11.500L11 20.500 18.500 10.500H12.500z"/>'),
  pin('<path d="M8.500 4h7M10 4v6l-2.500 3.500h9L14 10V4M12 13.500V20"/>'),
  record('<circle cx="12" cy="12" r="8"/>'
      '<circle cx="12" cy="12" r="3" fill="#fff"/>'),
  phone(
      '<path d="M6 4h3l1.500 4.500-2 1.500a11 11 0 0 0 5.500 5.500l1.500-2L20 15'
      'v3a2 2 0 0 1-2 2A14 14 0 0 1 4 6a2 2 0 0 1 2-2z"/>'),
  chat(
      '<path d="M5 5h14a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2h-7l-4.500 3.500V17H5a2 2 0 0 1-2-2V7a2 2 0 0 1 2-2z"/>'),
  folderNew(
      '<path d="M3.500 8V6.500a2 2 0 0 1 2-2h3.700l2.300 2.500h7a2 2 0 0 1 2 2v8.500a2 2 0 0 1-2 2h-13a2 2 0 0 1-2-2zM12 10.500v5.500M9.250 13.250h5.500"/>'),
  file(
      '<path d="M6 3.500h7.500L18.500 8.500v10.500a1.500 1.500 0 0 1-1.500 1.500H6A1.500 1.500 0 0 1 4.500 19V5A1.500 1.500 0 0 1 6 3.500zM13 4v5h5"/>'),
  home('<path d="M4 11l8-7 8 7M6 9.500V19.500h12V9.500"/>'),
  search('<circle cx="11" cy="11" r="6"/><path d="M15.500 15.500 20 20"/>'),
  folder(
      '<path d="M3.500 8V6.500a2 2 0 0 1 2-2h3.700l2.300 2.500h7a2 2 0 0 1 2 2v8.500a2 2 0 0 1-2 2h-13a2 2 0 0 1-2-2z"/>'),
  check('<path d="M5 12.5l4.5 4.5L19 7.5"/>'),
  chevronLeft('<path d="M14.5 6l-6 6 6 6"/>'),
  chevronRight('<path d="M9.5 6l6 6-6 6"/>'),
  chevronUpDown('<path d="M8 9.5l4-4 4 4M8 14.5l4 4 4-4"/>'),
  camera(
      '<rect x="3" y="6.5" width="12.5" height="11" rx="2.5"/><path d="M15.5 10.5 21 7.5v9l-5.5-3"/>'),
  terminal(
      '<rect x="3" y="4.5" width="18" height="15" rx="2.5"/><path d="M7 9.5l3 2.5-3 2.5M12.5 15H17"/>'),
  link(
      '<path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1"/>'),
  lock(
      '<rect x="5" y="10.5" width="14" height="9.5" rx="2.5"/><path d="M8 10.5V8a4 4 0 0 1 8 0v2.5"/>'),
  globe(
      '<circle cx="12" cy="12" r="8.5"/><path d="M3.5 12h17M12 3.5c5 5.5 5 11.5 0 17-5-5.500-5-11.500 0-17z"/>'),
  info('<circle cx="12" cy="12" r="8.5"/><path d="M12 11v5M12 8h.01"/>'),
  wrench(
      '<path d="M14.500 6.500a4 4 0 0 1 5-1.200L17 7.800l1.200 1.200 2.500-2.500a4 4 0 0 1-5.400 5L9 18a2.100 2.100 0 0 1-3-3l6.500-6.300a4 4 0 0 1 2-2.200z"/>'),
  trash(
      '<path d="M4.500 7h15M9.500 7V4.500h5V7M6.500 7l1 12.500h9l1-12.500"/>'),
  key('<circle cx="8" cy="15" r="4"/><path d="M11 12l8.500-8.500M16 7l3 3"/>'),
  user(
      '<circle cx="12" cy="8.500" r="4"/><path d="M4.500 20c1-4 4-5.500 7.500-5.500s6.500 1.500 7.500 5.500"/>'),
  color('<circle cx="9" cy="9.5" r="5.5"/><circle cx="15" cy="14.5" r="5.5"/>'),
  sound('<path d="M4 9.5v5h3.5L12 18.5v-13L7.5 9.5zM16 9a4 4 0 0 1 0 6"/>'),
  gauge('<path d="M4 17a8.5 8.5 0 1 1 16 0M12 15l4-5"/>'),
  screens('<rect x="3" y="4" width="12" height="9" rx="1.8"/>'
      '<path d="M18.5 8.5h.7A1.8 1.8 0 0 1 21 10.3v6.4a1.8 1.8 0 0 1-1.8 1.8h-8.4A1.8 1.8 0 0 1 9 16.7V16"/>');

  const NearIcons(this.path);
  final String path;
}

class NearIcon extends StatelessWidget {
  final NearIcons icon;
  final double size;
  final Color color;
  const NearIcon(this.icon,
      {Key? key, this.size = 18, this.color = Colors.white})
      : super(key: key);

  @override
  Widget build(BuildContext context) => SvgPicture.string(
        '<svg viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="1.8" '
        'stroke-linecap="round" stroke-linejoin="round">${icon.path}</svg>',
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      );
}

/// The two overlapping screens of the app icon.
class NearLogo extends StatelessWidget {
  final double size;
  const NearLogo({Key? key, this.size = 30}) : super(key: key);

  @override
  Widget build(BuildContext context) => SvgPicture.string(
        '<svg viewBox="70 90 372 332">'
        '<rect x="82" y="104" width="236" height="176" rx="30" fill="none" stroke="#FFFFFF" stroke-width="32"/>'
        '<rect x="194" y="232" width="236" height="176" rx="30" fill="#FFFFFF" stroke="#143A92" stroke-width="28"/>'
        '</svg>',
        width: size,
        height: size,
      );
}

/// A tappable area with hover and keyboard focus feedback.
class NearTap extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final GestureTapDownCallback? onSecondaryTapDown;
  final BorderRadius radius;
  final Color? color;
  final Color hover;
  final String? tooltip;
  final bool? selected;

  const NearTap({
    Key? key,
    required this.child,
    required this.onTap,
    this.onDoubleTap,
    this.onSecondaryTapDown,
    this.radius = const BorderRadius.all(Radius.circular(10)),
    this.color,
    this.hover = const Color(0x1FFFFFFF),
    this.tooltip,
    this.selected,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Widget w = Material(
      color: color ?? Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        onDoubleTap: onDoubleTap,
        onSecondaryTapDown: onSecondaryTapDown,
        borderRadius: radius,
        hoverColor: hover,
        focusColor: hover.withOpacity(0.35),
        highlightColor: hover,
        splashFactory: NoSplash.splashFactory,
        child: child,
      ),
    );
    if (tooltip != null) {
      w = Tooltip(
        message: tooltip!,
        waitDuration: const Duration(milliseconds: 600),
        child: w,
      );
    }
    return Semantics(button: true, selected: selected, child: w);
  }
}

class NearIconButton extends StatelessWidget {
  final NearIcons icon;
  final String tooltip;
  final VoidCallback? onTap;
  final double width;
  final double height;
  final double radius;
  final bool filled;
  final bool active;

  const NearIconButton({
    Key? key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.width = 40,
    this.height = 40,
    this.radius = 10,
    this.filled = false,
    this.active = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) => NearTap(
        onTap: onTap,
        tooltip: tooltip,
        selected: active ? true : null,
        radius: BorderRadius.circular(radius),
        color: active
            ? const Color(0x42FFFFFF)
            : (filled ? Near.control : Colors.transparent),
        child: SizedBox(
          width: width,
          height: height,
          child: Center(child: NearIcon(icon)),
        ),
      );
}

/// The white button. One per screen: the thing to do next.
class NearPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final double height;
  final double padding;
  final double radius;
  final double fontSize;

  const NearPrimaryButton({
    Key? key,
    required this.label,
    required this.onTap,
    this.height = 48,
    this.padding = 34,
    this.radius = 14,
    this.fontSize = 16,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) => NearTap(
        onTap: onTap,
        color: Colors.white,
        hover: const Color(0x1F0A2463),
        radius: BorderRadius.circular(radius),
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: padding),
          child: Center(
            widthFactor: 1,
            child: Text(label,
                maxLines: 1,
                style: Near.style(fontSize,
                    weight: FontWeight.w600, color: Near.navy)),
          ),
        ),
      );
}

class NearGlass extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double? width;
  final double? height;

  const NearGlass({
    Key? key,
    required this.child,
    this.radius = 16,
    this.padding = EdgeInsets.zero,
    this.width,
    this.height,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x2BFFFFFF), Color(0x17FFFFFF)],
          ),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Near.glassLine),
        ),
        child: child,
      );
}

/// macOS-style segmented control. [solid] marks the choice in white, for use on
/// bars; otherwise it is a lighter glass, for use next to a white button.
class NearSegment<T> extends StatelessWidget {
  final Map<T, String> items;
  final T? value;
  final ValueChanged<T>? onChanged;
  final double height;
  final double radius;
  final double inset;
  final double padding;
  final double fontSize;
  final bool solid;
  final Map<T, String> tooltips;

  const NearSegment({
    Key? key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.height = 32,
    this.radius = 9,
    this.inset = 2,
    this.padding = 14,
    this.fontSize = 13,
    this.solid = true,
    this.tooltips = const {},
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: EdgeInsets.all(inset),
      decoration: BoxDecoration(
        color: solid ? const Color(0x24FFFFFF) : Near.glass,
        borderRadius: BorderRadius.circular(radius),
        border: solid ? null : Border.all(color: Near.glassLine),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: items.entries.map((e) {
          final on = e.key == value;
          return NearTap(
            onTap: onChanged == null ? null : () => onChanged!(e.key),
            tooltip: tooltips[e.key],
            selected: on,
            radius: BorderRadius.circular(radius - inset),
            hover:
                on && solid ? const Color(0x140A2463) : const Color(0x1FFFFFFF),
            color: on
                ? (solid ? Colors.white : const Color(0x47FFFFFF))
                : Colors.transparent,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: padding),
              child: Center(
                widthFactor: 1,
                child: Text(e.value,
                    maxLines: 1,
                    style: Near.style(fontSize,
                        weight: FontWeight.w600,
                        color: on && solid ? Near.navy : Colors.white)),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Close, minimize and zoom, as on a Mac. The signs show on hover.
class NearWindowButtons extends StatefulWidget {
  final VoidCallback? onClose;
  final VoidCallback? onMinimize;
  final VoidCallback? onZoom;
  final String closeTip;
  final String minimizeTip;
  final String zoomTip;

  const NearWindowButtons({
    Key? key,
    this.onClose,
    this.onMinimize,
    this.onZoom,
    this.closeTip = '',
    this.minimizeTip = '',
    this.zoomTip = '',
  }) : super(key: key);

  @override
  State<NearWindowButtons> createState() => _NearWindowButtonsState();
}

class _NearWindowButtonsState extends State<NearWindowButtons> {
  bool _hover = false;

  Widget _dot(Color color, String sign, String tip, VoidCallback onTap) {
    return Tooltip(
      message: tip,
      waitDuration: const Duration(milliseconds: 800),
      child: Semantics(
        button: true,
        label: tip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 22,
            height: 40,
            child: Center(
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0x26000000), width: .5),
                ),
                child: _hover
                    ? SvgPicture.string(
                        '<svg viewBox="0 0 13 13" stroke="#3B1200" stroke-opacity=".75" '
                        'stroke-width="1.3" stroke-linecap="round" fill="none">$sign</svg>')
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.onClose != null)
              _dot(Near.danger, '<path d="M4.2 4.2l4.6 4.6M8.8 4.2L4.2 8.8"/>',
                  widget.closeTip, widget.onClose!),
            if (widget.onMinimize != null)
              _dot(Near.warn, '<path d="M3.6 6.5h5.8"/>', widget.minimizeTip,
                  widget.onMinimize!),
            if (widget.onZoom != null)
              _dot(Near.online, '<path d="M6.5 3.6v5.8M3.6 6.5h5.8"/>',
                  widget.zoomTip, widget.onZoom!),
          ],
        ),
      );
}

/// The blue waves behind the main window.
class NearBackdrop extends StatelessWidget {
  /// Width of the translucent sidebar on the left, 0 for none.
  final double sidebar;
  const NearBackdrop({Key? key, this.sidebar = 0}) : super(key: key);

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const CustomPaint(painter: _GlowPainter()),
            if (sidebar > 0)
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: sidebar,
                  decoration: const BoxDecoration(
                    color: Color(0x6B06143A),
                    border: Border(right: BorderSide(color: Color(0x24FFFFFF))),
                  ),
                ),
              ),
          ],
        ),
      );
}

class _GlowPainter extends CustomPainter {
  const _GlowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(
        all,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Near.night, Near.deep],
          ).createShader(all));
    // One soft light from the top right, so glass has something to show.
    canvas.drawRect(
        all,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(.75, -1.1),
            radius: 1.25,
            colors: [Color(0x8C2F6BFF), Color(0x001B4FD0)],
          ).createShader(all));
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) => false;
}

/// The filled slider of the macOS control center.
class NearSlider extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final String label;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;

  const NearSlider({
    Key? key,
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    this.divisions,
    required this.onChanged,
    this.onChangeEnd,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 26,
        child: SliderTheme(
          data: const SliderThemeData(
            trackHeight: 26,
            trackShape: _FilledTrack(),
            thumbShape:
                RoundSliderThumbShape(enabledThumbRadius: 13, elevation: 2),
            overlayShape: RoundSliderOverlayShape(overlayRadius: 13),
            activeTrackColor: Colors.white,
            inactiveTrackColor: Color(0x33FFFFFF),
            thumbColor: Colors.white,
            overlayColor: Color(0x330A2463),
            activeTickMarkColor: Colors.transparent,
            inactiveTickMarkColor: Colors.transparent,
            showValueIndicator: ShowValueIndicator.never,
          ),
          child: Slider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: divisions,
            semanticFormatterCallback: (_) => label,
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
        ),
      );
}

class _FilledTrack extends SliderTrackShape {
  const _FilledTrack();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    // Inset by the thumb, so that it never leaves the track.
    final h = sliderTheme.trackHeight!;
    return Rect.fromLTWH(
        offset.dx + h / 2,
        offset.dy + (parentBox.size.height - h) / 2,
        parentBox.size.width - h,
        h);
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final h = sliderTheme.trackHeight!;
    final full = Rect.fromLTWH(offset.dx,
        offset.dy + (parentBox.size.height - h) / 2, parentBox.size.width, h);
    final r = Radius.circular(h / 2);
    context.canvas.drawRRect(RRect.fromRectAndRadius(full, r),
        Paint()..color = sliderTheme.inactiveTrackColor!);
    context.canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTRB(
                full.left, full.top, thumbCenter.dx + h / 2, full.bottom),
            r),
        Paint()..color = sliderTheme.activeTrackColor!);
  }
}
