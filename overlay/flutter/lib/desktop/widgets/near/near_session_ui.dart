// The controls of a remote session. They only draw, see near_ui.dart.
// What they show and do comes from near_session.dart.

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'near_home.dart' show NearStatusDot;
import 'near_ui.dart';

const kNearModeNames = {'smooth': 'Mượt', 'sharp': 'Nét'};
const kNearModeTips = {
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
  final VoidCallback onMore;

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
    required this.onMore,
  }) : super(key: key);

  static const double minQuality = 25, maxQuality = 200;
  static const double minFps = 30, maxFps = 240;

  static Widget _box(Widget child) => Container(
        decoration: BoxDecoration(
          color: const Color(0x1FFFFFFF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x29FFFFFF)),
        ),
        child: child,
      );

  Widget _slider(String name, String value, double v, double min, double max,
          int divisions, ValueChanged<double> on, ValueChanged<double> end) =>
      _box(Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          children: [
            Row(children: [
              Expanded(
                  child: Text(name,
                      style: Near.style(14, weight: FontWeight.w600))),
              Text(value, style: Near.style(14, weight: FontWeight.w600)),
            ]),
            const SizedBox(height: 8),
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
          radius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
            child: Row(children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? Colors.white : const Color(0x2EFFFFFF)),
                child: Center(
                    child:
                        NearIcon(icon, color: on ? Near.navy : Colors.white)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Near.style(14, weight: FontWeight.w600)
                            .copyWith(height: 1.3)),
                    Text(onTap == null ? 'Không có' : (on ? onText : offText),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Near.style(13, color: Near.text2)
                            .copyWith(height: 1.3)),
                  ],
                ),
              ),
            ]),
          ),
        )),
      );

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    return Container(
      width: 336,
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
            padding: const EdgeInsets.all(12),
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
                const SizedBox(height: 10),
                _slider('Độ mượt', '${fps.round()} FPS', fps, minFps, maxFps,
                    35, onFps, onFpsEnd),
                const SizedBox(height: 10),
                Row(children: [
                  _tile(NearIcons.color, 'Màu chuẩn', trueColor, '4:4:4', 'Tắt',
                      onTrueColor),
                  const SizedBox(width: 10),
                  _tile(NearIcons.sound, 'Âm thanh', sound, 'Bật', 'Tắt',
                      onSound),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  _tile(NearIcons.expand, 'Vừa cửa sổ', fit, 'Bật', 'Cỡ thật',
                      onFit),
                  const SizedBox(width: 10),
                  _tile(NearIcons.gauge, 'Thông số', stats, 'Đang hiện',
                      'Đang ẩn', onStats),
                ]),
                const SizedBox(height: 10),
                NearTap(
                  onTap: onMore,
                  radius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 40,
                    child: Center(
                        child: Text('Tùy chọn khác',
                            style: Near.style(14, weight: FontWeight.w500))),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the floating controls of a full screen session can do.
class NearFloatActions {
  final VoidCallback onPanel;
  final VoidCallback? onSendFile;
  final VoidCallback? onNextMonitor;
  final String monitorLabel;
  final VoidCallback onFullscreen;
  final VoidCallback onMinimize;
  final VoidCallback onChip;
  final VoidCallback onIcon;
  final VoidCallback onBar;
  final VoidCallback onDisconnect;

  const NearFloatActions({
    required this.onPanel,
    this.onSendFile,
    this.onNextMonitor,
    this.monitorLabel = '',
    required this.onFullscreen,
    required this.onMinimize,
    required this.onChip,
    required this.onIcon,
    required this.onBar,
    required this.onDisconnect,
  });
}

class NearFloatBar extends StatelessWidget {
  final String name;
  final String status;
  final String? mode;
  final ValueChanged<String> onMode;
  final bool panelOpen;
  final bool fullscreen;
  final NearFloatActions actions;
  final GestureDragUpdateCallback? onDrag;
  final GestureDragEndCallback? onDragEnd;

  const NearFloatBar({
    Key? key,
    required this.name,
    required this.status,
    required this.mode,
    required this.onMode,
    required this.panelOpen,
    required this.fullscreen,
    required this.actions,
    this.onDrag,
    this.onDragEnd,
  }) : super(key: key);

  Widget _icon(NearIcons i, String tip, VoidCallback on,
          {bool active = false}) =>
      NearIconButton(
          icon: i, tooltip: tip, onTap: on, radius: 20, active: active);

  @override
  Widget build(BuildContext context) => Container(
        height: 56,
        padding: const EdgeInsets.fromLTRB(18, 0, 8, 0),
        decoration:
            Near.floating.copyWith(borderRadius: BorderRadius.circular(28)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DragLabel(
                name: name,
                status: status,
                onDrag: onDrag,
                onDragEnd: onDragEnd),
            const SizedBox(width: 12),
            NearSegment<String>(
                items: kNearModeNames,
                tooltips: kNearModeTips,
                value: mode,
                onChanged: onMode,
                height: 40,
                radius: 18,
                inset: 3,
                padding: 15,
                fontSize: 14),
            const SizedBox(width: 12),
            _icon(NearIcons.sliders, 'Hình ảnh và âm thanh', actions.onPanel,
                active: panelOpen),
            if (actions.onNextMonitor != null)
              _icon(NearIcons.screens, 'Đổi màn hình ${actions.monitorLabel}',
                  actions.onNextMonitor!),
            if (actions.onSendFile != null)
              _icon(NearIcons.send, 'Gửi file', actions.onSendFile!),
            _icon(
                fullscreen ? NearIcons.shrink : NearIcons.expand,
                fullscreen ? 'Thoát toàn màn hình' : 'Toàn màn hình',
                actions.onFullscreen),
            _icon(NearIcons.minimize, 'Ẩn xuống thanh tác vụ',
                actions.onMinimize),
            _icon(NearIcons.chevronUp, 'Thu gọn', actions.onChip),
            const SizedBox(width: 12),
            NearPrimaryButton(
                label: 'Ngắt',
                onTap: actions.onDisconnect,
                height: 40,
                padding: 18,
                radius: 20,
                fontSize: 14),
          ],
        ),
      );
}

class NearFloatChip extends StatelessWidget {
  final String name;
  final String status;
  final Color dot;
  final NearFloatActions actions;
  final GestureDragUpdateCallback? onDrag;
  final GestureDragEndCallback? onDragEnd;

  const NearFloatChip({
    Key? key,
    required this.name,
    required this.status,
    required this.dot,
    required this.actions,
    this.onDrag,
    this.onDragEnd,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) => Container(
        height: 48,
        padding: const EdgeInsets.fromLTRB(16, 0, 3, 0),
        decoration:
            Near.floating.copyWith(borderRadius: BorderRadius.circular(24)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            NearStatusDot(dot, ring: true),
            const SizedBox(width: 10),
            _DragLabel(
                name: name,
                status: status,
                gap: 10,
                onDrag: onDrag,
                onDragEnd: onDragEnd,
                onTap: actions.onBar),
            const SizedBox(width: 10),
            NearIconButton(
                icon: NearIcons.chevronDown,
                tooltip: 'Mở rộng',
                radius: 20,
                onTap: actions.onBar),
            NearIconButton(
                icon: NearIcons.minus,
                tooltip: 'Thu thành icon',
                radius: 20,
                onTap: actions.onIcon),
          ],
        ),
      );
}

class NearFloatIcon extends StatelessWidget {
  final Color dot;
  final VoidCallback onTap;
  final GestureDragUpdateCallback? onDrag;
  final GestureDragEndCallback? onDragEnd;

  const NearFloatIcon({
    Key? key,
    required this.dot,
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
            Container(
              width: 56,
              height: 56,
              decoration: Near.floating
                  .copyWith(borderRadius: BorderRadius.circular(18)),
              child: NearTap(
                onTap: onTap,
                tooltip: 'Mở thanh điều khiển',
                radius: BorderRadius.circular(17),
                child: const Center(child: NearLogo(size: 30)),
              ),
            ),
            Positioned(
                right: -3, top: -3, child: NearStatusDot(dot, ring: true)),
          ],
        ),
      );
}

class _DragLabel extends StatelessWidget {
  final String name;
  final String status;
  final double gap;
  final VoidCallback? onTap;
  final GestureDragUpdateCallback? onDrag;
  final GestureDragEndCallback? onDragEnd;

  const _DragLabel({
    required this.name,
    required this.status,
    this.gap = 12,
    this.onTap,
    this.onDrag,
    this.onDragEnd,
  });

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onHorizontalDragUpdate: onDrag,
          onHorizontalDragEnd: onDragEnd,
          child: SizedBox(
            height: 46,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Near.style(14, weight: FontWeight.w600)),
                ),
                if (status.isNotEmpty) ...[
                  SizedBox(width: gap),
                  Text(status,
                      maxLines: 1, style: Near.style(14, color: Near.text2)),
                ],
              ],
            ),
          ),
        ),
      );
}
