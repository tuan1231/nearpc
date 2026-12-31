// The pieces of NearPC's main window. They only draw, see near_ui.dart.

import 'package:flutter/material.dart';

import 'near_controls.dart';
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
          height: 44,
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
              Tooltip(
                message: online ? 'Đang bật' : 'Đang tắt',
                child: NearStatusDot(
                    online ? Near.online : const Color(0x59FFFFFF)),
              ),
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
        padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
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
        radius: 15,
        height: 30,
        padding: const EdgeInsets.fromLTRB(13, 0, 3, 0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, style: Near.style(13)),
            const SizedBox(width: 10),
            NearPrimaryButton(
                label: button,
                onTap: onTap,
                height: 24,
                padding: 11,
                radius: 12,
                fontSize: 12.5),
          ],
        ),
      );
}

/// The chosen machine and what can be done with it.
class NearMachinePage extends StatelessWidget {
  final String name;
  final String id;
  final bool online;

  /// Without the server nobody can tell whether the machine is on.
  final bool serverAnswers;
  final VoidCallback onConnect;

  /// Opens the menu of rarely used things under the button at [anchor].
  final void Function(Rect anchor) onMore;
  final List<NearAction> actions;

  /// The picture choices: value, name, what it is good for.
  final List<(String, String, String)> modes;
  final String mode;
  final ValueChanged<String> onMode;

  const NearMachinePage({
    Key? key,
    required this.name,
    required this.id,
    required this.online,
    this.serverAnswers = true,
    required this.onConnect,
    required this.onMore,
    required this.actions,
    required this.modes,
    required this.mode,
    required this.onMode,
  }) : super(key: key);

  String get _state => online
      ? 'Đang bật'
      : serverAnswers
          ? 'Đang tắt'
          : 'Chưa rõ trạng thái';

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Text(text,
            style: Near.style(13, weight: FontWeight.w600, color: Near.text3)),
      );

  Widget _header() => Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Near.glass,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Near.glassLine),
            ),
            child: Center(
                child: NearIcon(NearIcons.monitor,
                    size: 26, color: online ? Colors.white : Near.text3)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Near.style(22, weight: FontWeight.w700)
                        .copyWith(height: 1.25, letterSpacing: -.3)),
                const SizedBox(height: 2),
                Row(children: [
                  NearStatusDot(online ? Near.online : Near.text3),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text('$_state, ID $id',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Near.style(13, color: Near.text2)),
                  ),
                ]),
              ],
            ),
          ),
        ],
      );

  Widget _buttons() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Builder(
            builder: (context) => NearIconButton(
              icon: NearIcons.more,
              tooltip: 'Thêm',
              filled: true,
              radius: 12,
              onTap: () => onMore(nearRectOf(context)),
            ),
          ),
          const SizedBox(width: 10),
          NearPrimaryButton(
              label: 'Kết nối',
              onTap: onConnect,
              height: 40,
              padding: 26,
              radius: 12,
              fontSize: 14),
        ],
      );

  Widget _modeCard((String, String, String) m) => _ModeCard(
        label: m.$2,
        note: m.$3,
        selected: m.$1 == mode,
        onTap: () => onMode(m.$1),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final narrow = box.maxWidth < 430;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (narrow) ...[
                  _header(),
                  const SizedBox(height: 14),
                  Align(alignment: Alignment.centerLeft, child: _buttons()),
                ] else
                  Row(children: [
                    Expanded(child: _header()),
                    const SizedBox(width: 16),
                    _buttons(),
                  ]),
                if (!online) ...[
                  const SizedBox(height: 16),
                  NearNotice(
                      text: serverAnswers
                          ? 'Máy này đang tắt hoặc chưa mở NearPC. Mở NearPC ở máy đó rồi bấm Kết nối.'
                          : 'Máy chủ không trả lời. Cứ bấm Kết nối, NearPC sẽ thử nối thẳng bằng địa chỉ IP.'),
                ],
                const SizedBox(height: 26),
                _title('Kiểu hình ảnh'),
                if (narrow)
                  for (final m in modes) ...[
                    if (m != modes.first) const SizedBox(height: 8),
                    _modeCard(m),
                  ]
                else
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final m in modes) ...[
                          if (m != modes.first) const SizedBox(width: 12),
                          Expanded(child: _modeCard(m)),
                        ],
                      ],
                    ),
                  ),
                if (!modes.any((e) => e.$1 == mode))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                    child: Text('Đang dùng mức bạn tự chỉnh.',
                        style: Near.style(13, color: Near.text3)),
                  ),
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  _title('Việc khác với máy này'),
                  Row(children: [
                    for (final a in actions) ...[
                      if (a != actions.first) const SizedBox(width: 12),
                      Expanded(child: _ActionTile(a)),
                    ],
                  ]),
                ],
              ],
            ),
          );
        },
      );
}

class NearAction {
  final NearIcons icon;
  final String label;
  final String tip;
  final VoidCallback onTap;
  const NearAction(this.icon, this.label, this.tip, this.onTap);
}

class _ActionTile extends StatelessWidget {
  final NearAction action;
  const _ActionTile(this.action);

  @override
  Widget build(BuildContext context) => NearTap(
        onTap: action.onTap,
        tooltip: action.tip,
        color: const Color(0x14FFFFFF),
        radius: BorderRadius.circular(12),
        child: Container(
          height: 84,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x24FFFFFF)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              NearIcon(action.icon, size: 22, color: Near.sky),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(action.label,
                    maxLines: 1,
                    style: Near.style(13, weight: FontWeight.w500)),
              ),
            ],
          ),
        ),
      );
}

class _ModeCard extends StatelessWidget {
  final String label;
  final String note;
  final bool selected;
  final VoidCallback onTap;
  const _ModeCard(
      {required this.label,
      required this.note,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) => NearTap(
        onTap: onTap,
        selected: selected,
        color: selected ? const Color(0x662F6BFF) : const Color(0x14FFFFFF),
        radius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: selected ? Near.sky : const Color(0x24FFFFFF)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                    child: Text(label,
                        style: Near.style(15, weight: FontWeight.w600))),
                SizedBox(
                    width: 18,
                    height: 18,
                    child: selected
                        ? const NearIcon(NearIcons.check, size: 18)
                        : null),
              ]),
              const SizedBox(height: 2),
              Text(note, style: Near.style(13, color: Near.text2)),
            ],
          ),
        ),
      );
}

/// Shown until there is a machine to connect to.
class NearMachineEmpty extends StatelessWidget {
  const NearMachineEmpty({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const NearIcon(NearIcons.monitor, size: 44, color: Near.sky),
              const SizedBox(height: 18),
              Text('Kết nối máy đầu tiên',
                  textAlign: TextAlign.center,
                  style: Near.style(22, weight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(
                  'Mở NearPC ở máy kia, rồi nhập ID của máy đó vào ô bên trái.',
                  textAlign: TextAlign.center,
                  style: Near.style(14, color: Near.text2)),
            ],
          ),
        ),
      );
}
