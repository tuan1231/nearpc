// The controls of a remote session. They only draw, see near_ui.dart.
// What they show and do comes from near_session.dart.

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'near_home.dart' show NearStatusDot;
import 'near_ui.dart';

const kNearModeNames = {'game': 'Game', 'smooth': 'Mượt', 'sharp': 'Nét'};
const kNearModeTips = {
  'game': 'Giữ FPS và độ trễ, tự giảm nét khi cần',
  'smooth': '144 FPS, hợp dùng hằng ngày',
  'sharp': 'Chữ và màu rõ nhất ở 60 FPS',
};

/// The picture and sound settings, as in the macOS control center.
class NearControlPanel extends StatelessWidget {
  final double quality;
  final double fps;
  final ValueChanged<double> onQuality;
  final ValueChanged<double> onQualityEnd;
  final ValueChanged<double> onFps;
  final ValueChanged<double> onFpsEnd;

  final bool trueColor;
  final bool sound;
  final bool fit;
  final bool stats;
  final VoidCallback? onTrueColor;
  final VoidCallback? onSound;
  final VoidCallback onFit;
  final VoidCallback onStats;

  final VoidCallback onCopyStats;

  /// Leads to the menus where nothing else does.
  final VoidCallback? onMore;

  const NearControlPanel({
    Key? key,
    required this.quality,
    required this.fps,
    required this.onQuality,
    required this.onQualityEnd,
    required this.onFps,
    required this.onFpsEnd,
    required this.trueColor,
    required this.sound,
    required this.fit,
    required this.stats,
    required this.onTrueColor,
    required this.onSound,
    required this.onFit,
    required this.onStats,
    required this.onCopyStats,
    this.onMore,
  }) : super(key: key);

  static const double minQuality = 25, maxQuality = 200;
  static const double minFps = 30, maxFps = 240;

  static Widget _box(Widget child) => Container(
        decoration: BoxDecoration(
          color: const Color(0x1FFFFFFF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0x29FFFFFF)),
        ),
        child: child,
      );

  Widget _slider(String name, String value, double v, double min, double max,
          int divisions, ValueChanged<double> on, ValueChanged<double> end) =>
      _box(Padding(
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
        child: Column(
          children: [
            Row(children: [
              Expanded(
                  child: Text(name,
                      style: Near.style(13, weight: FontWeight.w600))),
              Text(value, style: Near.style(13, weight: FontWeight.w600)),
            ]),
            const SizedBox(height: 5),
            NearSlider(
                value: v,
                min: min,
                max: max,
                divisions: divisions,
                label: '$name $value',
                onChanged: on,
                onChangeEnd: end),
          ],
        ),
      ));

  Widget _tile(NearIcons icon, String name, bool on, String onText,
          String offText, VoidCallback? onTap) =>
      Expanded(
        child: _box(NearTap(
          onTap: onTap,
          selected: on,
          radius: BorderRadius.circular(11),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(9, 8, 6, 8),
            child: Row(children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? Colors.white : const Color(0x2EFFFFFF)),
                child: Center(
                    child: NearIcon(icon,
                        size: 15, color: on ? Near.navy : Colors.white)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Near.style(13, weight: FontWeight.w600)
                            .copyWith(height: 1.3)),
                    Text(onTap == null ? 'Không có' : (on ? onText : offText),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Near.style(12, color: Near.text2)
                            .copyWith(height: 1.3)),
                  ],
                ),
              ),
            ]),
          ),
        )),
      );

  Widget _link(String name, VoidCallback onTap) => Expanded(
        child: NearTap(
          onTap: onTap,
          radius: BorderRadius.circular(12),
          child: SizedBox(
            height: 36,
            child: Center(
                child:
                    Text(name, style: Near.style(13, weight: FontWeight.w500))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Container(
      width: 284,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
              color: Color(0x6606153A), blurRadius: 50, offset: Offset(0, 20)),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xC70C2668),
              borderRadius: radius,
              border: Border.all(color: const Color(0x47FFFFFF)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _slider('Độ nét', '${quality.round()}%', quality, minQuality,
                    maxQuality, 35, onQuality, onQualityEnd),
                const SizedBox(height: 7),
                _slider('Độ mượt', '${fps.round()} FPS', fps, minFps, maxFps,
                    35, onFps, onFpsEnd),
                const SizedBox(height: 7),
                Row(children: [
                  _tile(NearIcons.color, 'Màu chuẩn', trueColor, '4:4:4', 'Tắt',
                      onTrueColor),
                  const SizedBox(width: 7),
                  _tile(NearIcons.sound, 'Âm thanh', sound, 'Bật', 'Tắt',
                      onSound),
                ]),
                const SizedBox(height: 7),
                Row(children: [
                  _tile(NearIcons.expand, 'Vừa cửa sổ', fit, 'Bật', 'Cỡ thật',
                      onFit),
                  const SizedBox(width: 7),
                  _tile(NearIcons.gauge, 'Thông số', stats, 'Đang hiện',
                      'Đang ẩn', onStats),
                ]),
                const SizedBox(height: 5),
                Row(children: [
                  _link('Sao chép số đo', onCopyStats),
                  if (onMore != null) _link('Tùy chọn khác', onMore!),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the island over the picture can do.
class NearIslandActions {
  final VoidCallback onExpand;
  final VoidCallback onPanel;
  final VoidCallback? onSendFile;
  final VoidCallback? onNextMonitor;
  final String monitorLabel;
  final VoidCallback onMenus;
  final VoidCallback onMenusClosed;
  final VoidCallback onIcon;

  /// Without these the window has a bar of its own.
  final VoidCallback? onDisconnect;
  final VoidCallback? onMinimize;
  final VoidCallback? onFullscreen;

  const NearIslandActions({
    required this.onExpand,
    required this.onPanel,
    this.onSendFile,
    this.onNextMonitor,
    this.monitorLabel = '',
    required this.onMenus,
    required this.onMenusClosed,
    required this.onIcon,
    this.onDisconnect,
    this.onMinimize,
    this.onFullscreen,
  });
}

/// A small pane of glass over the picture. Follows the size of its content.
class NearIslandGlass extends StatelessWidget {
  final double radius;
  final Widget child;
  const NearIslandGlass({Key? key, required this.radius, required this.child})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: const [
          // Only outside, or it would dim the glass.
          BoxShadow(
              color: Color(0x4D06153A),
              blurRadius: 12,
              blurStyle: BlurStyle.outer),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: DecoratedBox(
            decoration: const BoxDecoration(color: Color(0xB80B2A74)),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: shape,
                border: Border.all(color: const Color(0x4DFFFFFF)),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x33FFFFFF), Color(0x0AFFFFFF)],
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The controls of a session: at rest a chip with the frame rate and the
/// delay, under the pointer a row of buttons.
class NearIsland extends StatefulWidget {
  final String name;
  final String fps;
  final String lag;
  final String tip;
  final Color dot;
  final bool expanded;
  final String? mode;
  final ValueChanged<String> onMode;
  final bool panelOpen;
  final bool fullscreen;

  /// The menus with everything else, in place of the buttons.
  final List<Widget>? menus;
  final NearIslandActions actions;
  final GestureDragStartCallback? onDragStart;
  final GestureDragUpdateCallback? onDrag;
  final GestureDragEndCallback? onDragEnd;

  const NearIsland({
    Key? key,
    required this.name,
    required this.fps,
    required this.lag,
    required this.tip,
    required this.dot,
    required this.expanded,
    required this.mode,
    required this.onMode,
    required this.panelOpen,
    required this.fullscreen,
    this.menus,
    required this.actions,
    this.onDragStart,
    this.onDrag,
    this.onDragEnd,
  }) : super(key: key);

  static const double restHeight = 28;
  static const double height = 38;

  @override
  State<NearIsland> createState() => _NearIslandState();
}

class _NearIslandState extends State<NearIsland> {
  static const _morph = Duration(milliseconds: 220);

  /// The click that opened the island must not go on to press a button that
  /// grew under the pointer.
  bool _settled = true;
  Timer? _settle;

  @override
  void didUpdateWidget(NearIsland old) {
    super.didUpdateWidget(old);
    if (old.expanded != widget.expanded) {
      _settled = false;
      _settle?.cancel();
      _settle = Timer(_morph, () {
        if (mounted) setState(() => _settled = true);
      });
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  Widget _icon(NearIcons i, String tip, VoidCallback on,
          {bool active = false}) =>
      NearIconButton(
          icon: i,
          tooltip: tip,
          onTap: on,
          width: 32,
          height: 30,
          radius: 15,
          size: 16,
          active: active);

  Widget _rest() => SizedBox(
        key: const ValueKey('rest'),
        height: NearIsland.restHeight,
        child: Tooltip(
          message: widget.tip,
          waitDuration: const Duration(milliseconds: 600),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.actions.onExpand,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NearStatusDot(widget.dot),
                  const SizedBox(width: 7),
                  if (widget.fps.isEmpty)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Text(widget.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Near.style(12.5, weight: FontWeight.w600)),
                    )
                  else
                    Text(widget.fps,
                        style: Near.style(12.5, weight: FontWeight.w600)),
                  if (widget.lag.isNotEmpty) ...[
                    const SizedBox(width: 7),
                    Text(widget.lag,
                        style: Near.style(12.5, color: Near.text2)),
                  ],
                ],
              ),
            ),
          ),
        ),
      );

  Widget _buttons() {
    final a = widget.actions;
    return SizedBox(
      key: const ValueKey('buttons'),
      height: NearIsland.height,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (a.onDisconnect != null) ...[
            const SizedBox(width: 9),
            NearWindowButtons(
              onClose: a.onDisconnect,
              onMinimize: a.onMinimize,
              onZoom: a.onFullscreen,
              closeTip: 'Ngắt kết nối',
              minimizeTip: 'Ẩn xuống thanh tác vụ',
              zoomTip:
                  widget.fullscreen ? 'Thoát toàn màn hình' : 'Toàn màn hình',
            ),
          ],
          const SizedBox(width: 8),
          NearSegment<String>(
              items: kNearModeNames,
              tooltips: kNearModeTips,
              value: widget.mode,
              onChanged: widget.onMode,
              height: 26,
              radius: 13,
              padding: 11,
              fontSize: 12.5),
          const SizedBox(width: 4),
          _icon(NearIcons.sliders, 'Hình ảnh và âm thanh', a.onPanel,
              active: widget.panelOpen),
          if (a.onNextMonitor != null)
            _icon(NearIcons.screens, 'Đổi màn hình ${a.monitorLabel}',
                a.onNextMonitor!),
          if (a.onSendFile != null)
            _icon(NearIcons.send, 'Gửi file', a.onSendFile!),
          _icon(NearIcons.more, 'Tùy chọn khác', a.onMenus),
          const SizedBox(width: 5),
        ],
      ),
    );
  }

  Widget _menus(List<Widget> menus) => SizedBox(
        key: const ValueKey('menus'),
        height: NearIsland.height,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 5),
            _icon(NearIcons.chevronLeft, 'Quay lại',
                widget.actions.onMenusClosed),
            ...menus,
            _icon(NearIcons.minus, 'Thu thành icon ở mép phải',
                widget.actions.onIcon),
            const SizedBox(width: 5),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => GestureDetector(
        onPanStart: widget.onDragStart,
        onPanUpdate: widget.onDrag,
        onPanEnd: widget.onDragEnd,
        child: NearIslandGlass(
          radius: NearIsland.height / 2,
          child: Material(
            type: MaterialType.transparency,
            child: AnimatedSize(
              duration: _morph,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: IgnorePointer(
                ignoring: widget.expanded && !_settled,
                child: AnimatedSwitcher(
                  duration: _morph,
                  reverseDuration: Duration.zero,
                  layoutBuilder: (current, _) => current ?? const SizedBox(),
                  child: !widget.expanded
                      ? _rest()
                      : widget.menus != null
                          ? _menus(widget.menus!)
                          : _buttons(),
                ),
              ),
            ),
          ),
        ),
      );
}

/// The island put away at the edge of the picture.
class NearIslandIcon extends StatelessWidget {
  final Color dot;
  final String tip;
  final VoidCallback onTap;
  final GestureDragUpdateCallback? onDrag;
  final GestureDragEndCallback? onDragEnd;

  const NearIslandIcon({
    Key? key,
    required this.dot,
    required this.tip,
    required this.onTap,
    this.onDrag,
    this.onDragEnd,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) => GestureDetector(
        onVerticalDragUpdate: onDrag,
        onVerticalDragEnd: onDragEnd,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            NearIslandGlass(
              radius: 17,
              child: NearTap(
                onTap: onTap,
                tooltip: tip,
                radius: BorderRadius.circular(17),
                child: const SizedBox(
                    width: 34,
                    height: 34,
                    child: Center(child: NearLogo(size: 19))),
              ),
            ),
            Positioned(right: 1, top: 1, child: NearStatusDot(dot)),
          ],
        ),
      );
}
