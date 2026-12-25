// The pieces of NearPC's main window. They only draw, see near_ui.dart.

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'near_ui.dart';

const double kNearSidebarWidth = 268;

class NearStatusDot extends StatelessWidget {
  final Color color;
  final bool ring;
  const NearStatusDot(this.color, {Key? key, this.ring = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) => Container(
        width: ring ? 13 : 8,
        height: ring ? 13 : 8,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: ring ? Border.all(color: Colors.white, width: 2) : null,
        ),
      );
}

class NearMachineTile extends StatelessWidget {
  final String name;
  final bool online;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;
  final GestureTapDownCallback? onSecondaryTapDown;

  const NearMachineTile({
    Key? key,
    required this.name,
    required this.online,
    required this.selected,
    required this.onTap,
    required this.onDoubleTap,
    this.onSecondaryTapDown,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) => NearTap(
        onTap: onTap,
        onDoubleTap: onDoubleTap,
        onSecondaryTapDown: onSecondaryTapDown,
        selected: selected,
        radius: BorderRadius.circular(12),
        color: selected ? const Color(0x33FFFFFF) : Colors.transparent,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              NearIcon(NearIcons.monitor,
                  size: 20, color: online ? Colors.white : Near.text3),
              const SizedBox(width: 12),
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Near.style(14,
                        weight: selected ? FontWeight.w600 : FontWeight.w500,
                        color: online ? Colors.white : Near.text2)),
              ),
              const SizedBox(width: 8),
              Text(online ? 'Đang bật' : 'Đang tắt',
                  style:
                      Near.style(13, color: online ? Near.text2 : Near.text3)),
            ],
          ),
        ),
      );
}

class NearThisDevice extends StatefulWidget {
  /// Connection state shown at the top right of the card.
  final Widget status;
  final String id;
  final String password;

  /// False when the one-time password is turned off, so there is none to show.
  final bool hasPassword;
  final VoidCallback onCopyId;
  final VoidCallback onCopyPassword;
  final VoidCallback onRefreshPassword;
  final VoidCallback? onEditPassword;

  const NearThisDevice({
    Key? key,
    required this.status,
    required this.id,
    required this.password,
    required this.hasPassword,
    required this.onCopyId,
    required this.onCopyPassword,
    required this.onRefreshPassword,
    this.onEditPassword,
  }) : super(key: key);

  @override
  State<NearThisDevice> createState() => _NearThisDeviceState();
}

class _NearThisDeviceState extends State<NearThisDevice> {
  bool _show = false;

  Widget _field(String label, String value, VoidCallback? onTap,
          {String? tip}) =>
      NearTap(
        onTap: onTap,
        tooltip: tip,
        radius: BorderRadius.circular(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Near.style(13, color: Near.text3)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value,
                  maxLines: 1, style: Near.style(19, weight: FontWeight.w600)),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final password = !widget.hasPassword
        ? 'Mật khẩu riêng'
        : (_show ? widget.password : '••••••');
    return NearGlass(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Text('Máy này', style: Near.style(15, weight: FontWeight.w600)),
            const SizedBox(width: 8),
            Expanded(
                child: Align(
                    alignment: Alignment.centerRight, child: widget.status)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: _field(
                    'ID', widget.id.isEmpty ? '…' : widget.id, widget.onCopyId,
                    tip: 'Bấm để chép ID')),
            const SizedBox(width: 8),
            NearIconButton(
                icon: NearIcons.copy,
                tooltip: 'Chép ID',
                filled: true,
                onTap: widget.onCopyId),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: _field('Mật khẩu', password,
                    widget.hasPassword ? widget.onCopyPassword : null,
                    tip: widget.hasPassword ? 'Bấm để chép mật khẩu' : null)),
            const SizedBox(width: 8),
            if (widget.hasPassword) ...[
              NearIconButton(
                  icon: NearIcons.eye,
                  tooltip: _show ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
                  filled: true,
                  active: _show,
                  onTap: () => setState(() => _show = !_show)),
              const SizedBox(width: 8),
              NearIconButton(
                  icon: NearIcons.refresh,
                  tooltip: 'Đổi mật khẩu mới',
                  filled: true,
                  onTap: widget.onRefreshPassword),
            ] else if (widget.onEditPassword != null)
              NearIconButton(
                  icon: NearIcons.edit,
                  tooltip: 'Đặt mật khẩu',
                  filled: true,
                  onTap: widget.onEditPassword),
          ]),
        ],
      ),
    );
  }
}

/// A message with one action, for installing, errors and permissions.
class NearNotice extends StatelessWidget {
  final String title;
  final String text;
  final String button;
  final VoidCallback? onTap;
  final String? link;
  final VoidCallback? onLink;
  final VoidCallback? onClose;

  const NearNotice({
    Key? key,
    this.title = '',
    required this.text,
    this.button = '',
    this.onTap,
    this.link,
    this.onLink,
    this.onClose,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) => NearGlass(
        padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title.isNotEmpty)
                    Text(title, style: Near.style(14, weight: FontWeight.w600)),
                  if (text.isNotEmpty)
                    Text(text, style: Near.style(13, color: Near.text2)),
                  if (link != null)
                    InkWell(
                      onTap: onLink,
                      child: Text(link!,
                          style: Near.style(13, weight: FontWeight.w500)
                              .copyWith(decoration: TextDecoration.underline)),
                    ),
                ],
              ),
            ),
            if (button.isNotEmpty) ...[
              const SizedBox(width: 16),
              NearPrimaryButton(
                  label: button,
                  onTap: onTap,
                  height: 38,
                  padding: 18,
                  radius: 11,
                  fontSize: 14),
            ],
            if (onClose != null) ...[
              const SizedBox(width: 4),
              NearIconButton(
                  icon: NearIcons.close,
                  tooltip: 'Đóng',
                  width: 32,
                  height: 32,
                  onTap: onClose),
            ],
          ],
        ),
      );
}

class NearUpdatePill extends StatelessWidget {
  final String text;
  final String button;
  final VoidCallback onTap;
  const NearUpdatePill(
      {Key? key, required this.text, required this.button, required this.onTap})
      : super(key: key);

  @override
  Widget build(BuildContext context) => NearGlass(
        radius: 19,
        height: 38,
        padding: const EdgeInsets.fromLTRB(16, 0, 5, 0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, style: Near.style(14)),
            const SizedBox(width: 12),
            NearPrimaryButton(
                label: button,
                onTap: onTap,
                height: 26,
                padding: 12,
                radius: 13,
                fontSize: 13),
          ],
        ),
      );
}

class NearMonitorArt extends StatelessWidget {
  final double width;

  /// A dimmed screen for a machine that is off.
  final bool lit;
  const NearMonitorArt({Key? key, this.width = 400, this.lit = true})
      : super(key: key);

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: lit ? 1 : .55,
        child: SvgPicture.string(_monitorSvg,
            width: width, height: width * 304 / 420),
      );
}

/// The chosen machine and what can be done with it.
class NearHero extends StatelessWidget {
  final String name;
  final String id;
  final bool online;
  final VoidCallback onConnect;
  final VoidCallback onSendFile;
  final void Function(Offset position) onMore;

  /// The Mượt / Nét choice.
  final Widget mode;
  final String modeNote;

  const NearHero({
    Key? key,
    required this.name,
    required this.id,
    required this.online,
    required this.onConnect,
    required this.onSendFile,
    required this.onMore,
    required this.mode,
    required this.modeNote,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final art = (box.maxHeight - 250).clamp(120.0, 290.0) * 420 / 304;
          final width = art.clamp(0.0, box.maxWidth).toDouble();
          return Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NearMonitorArt(width: width, lit: online),
                  const SizedBox(height: 22),
                  Text(name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Near.style(32, weight: FontWeight.w700)
                          .copyWith(height: 1.2, letterSpacing: -.64)),
                  const SizedBox(height: 4),
                  Text(
                      online
                          ? 'ID $id'
                          : 'ID $id, máy đang tắt hoặc chưa mở NearPC',
                      textAlign: TextAlign.center,
                      style: Near.style(15, color: Near.text2)),
                  const SizedBox(height: 22),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      NearPrimaryButton(label: 'Kết nối', onTap: onConnect),
                      mode,
                      _GlassButton(
                          icon: NearIcons.send,
                          label: 'Gửi file',
                          onTap: onSendFile),
                      Builder(
                        builder: (context) => _GlassButton(
                          icon: NearIcons.more,
                          tooltip: 'Thêm',
                          onTap: () {
                            final b = context.findRenderObject() as RenderBox;
                            onMore(b.localToGlobal(Offset(0, b.size.height)));
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(modeNote,
                      textAlign: TextAlign.center,
                      style: Near.style(14, color: Near.text2)),
                ],
              ),
            ),
          );
        },
      );
}

/// Shown until there is a machine to connect to.
class NearHeroEmpty extends StatelessWidget {
  const NearHeroEmpty({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                NearMonitorArt(
                    width:
                        (box.maxHeight - 160).clamp(120.0, 290.0) * 420 / 304,
                    lit: false),
                const SizedBox(height: 22),
                Text('Kết nối máy đầu tiên',
                    textAlign: TextAlign.center,
                    style: Near.style(28, weight: FontWeight.w700)
                        .copyWith(height: 1.2, letterSpacing: -.5)),
                const SizedBox(height: 8),
                Text(
                    'Mở NearPC ở máy kia, rồi nhập ID của máy đó vào ô bên trái.',
                    textAlign: TextAlign.center,
                    style: Near.style(15, color: Near.text2)),
              ],
            ),
          ),
        ),
      );
}

class _GlassButton extends StatelessWidget {
  final NearIcons icon;
  final String? label;
  final String? tooltip;
  final VoidCallback onTap;
  const _GlassButton(
      {required this.icon, this.label, this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) => NearGlass(
        radius: 14,
        height: 48,
        child: NearTap(
          onTap: onTap,
          tooltip: tooltip,
          radius: BorderRadius.circular(13),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: label == null ? 14 : 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                NearIcon(icon),
                if (label != null) ...[
                  const SizedBox(width: 10),
                  Text(label!, style: Near.style(14, weight: FontWeight.w600)),
                ],
              ],
            ),
          ),
        ),
      );
}

const _monitorSvg = '''
<svg viewBox="0 0 420 304">
<defs><linearGradient id="s1" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#9CC2FF"/><stop offset="1" stop-color="#2F6BFF"/></linearGradient><linearGradient id="st" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#B9C8E8"/><stop offset="1" stop-color="#F4F8FF"/></linearGradient></defs>
<path d="M176 250h68l8 38h-84z" fill="url(#st)"/><rect x="138" y="286" width="144" height="9" rx="4.5" fill="#FFFFFF"/>
<rect x="14" y="8" width="392" height="246" rx="20" fill="#F4F8FF"/><rect x="24" y="18" width="372" height="226" rx="12" fill="url(#s1)"/>
<path d="M24 170c80-70 130 20 210-20s90-90 162-70v152a12 12 0 0 1-12 12H36a12 12 0 0 1-12-12z" fill="#1B4FD0"/>
<path d="M24 208c90-50 160 10 240-16s90-40 132-30v70a12 12 0 0 1-12 12H36a12 12 0 0 1-12-12z" fill="#0A2463"/>
<rect x="150" y="214" width="120" height="22" rx="8" fill="#FFFFFF" fill-opacity=".32"/><rect x="159" y="219" width="12" height="12" rx="3" fill="#FFFFFF"/><rect x="179" y="219" width="12" height="12" rx="3" fill="#9CC2FF"/><rect x="199" y="219" width="12" height="12" rx="3" fill="#FFFFFF"/><rect x="219" y="219" width="12" height="12" rx="3" fill="#9CC2FF"/><rect x="239" y="219" width="12" height="12" rx="3" fill="#FFFFFF"/>
</svg>''';
