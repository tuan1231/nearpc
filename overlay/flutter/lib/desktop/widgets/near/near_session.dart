// The picture and sound settings of a session, shared by the bar of its window
// and the controls that float over a full screen.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/dialog.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/models/model.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';

import '../../../common/formatter/id_formatter.dart';
import 'near_session_ui.dart';
import 'near_ui.dart';

/// Game, Mượt and Nét, the ways to use a connection. A peer whose settings were
/// changed by hand has none of them.
class NearMode {
  /// The name is known to src/client.rs, which has the picture get smaller
  /// before the frame rate drops.
  static const game = 'game';
  static const smooth = 'smooth';
  static const sharp = 'sharp';
  static const custom = 'custom';

  final int quality;
  final int fps;
  final bool trueColor;
  const NearMode._(this.quality, this.fps, this.trueColor);

  static const presets = {
    game: NearMode._(100, 144, false),
    smooth: NearMode._(100, 144, false),
    sharp: NearMode._(150, 60, true),
  };

  static const _option = 'nearpc-mode';
  static const _appliedOption = 'nearpc-mode-applied';

  /// The mode chosen for a peer that may not be connected.
  static String of(String id) =>
      _parse(bind.mainGetPeerOptionSync(id: id, key: _option));

  /// Takes effect at the next connection.
  static void choose(String id, String mode) {
    bind.mainSetPeerOptionSync(id: id, key: _option, value: mode);
    bind.mainSetPeerOptionSync(id: id, key: _appliedOption, value: '');
  }

  static String _parse(String? s) =>
      s == null || s.isEmpty ? smooth : (presets.containsKey(s) ? s : custom);

  static String note(String mode) =>
      kNearModeTips[mode] ?? 'Đang dùng mức bạn tự chỉnh';
}

class NearSession {
  static final _all = Expando<NearSession>();
  static NearSession of(FFI ffi) => _all[ffi] ??= NearSession._(ffi);

  NearSession._(this.ffi);

  final FFI ffi;

  final mode = NearMode.smooth.obs;
  final quality = 100.0.obs;
  final fps = 144.0.obs;
  final trueColor = false.obs;
  final sound = true.obs;
  final fit = true.obs;
  final stats = false.obs;

  /// The panel with the settings above.
  final panel = false.obs;

  /// The menus with everything else.
  final menus = false.obs;

  /// Whether one of [menus] is open.
  final dropdown = false.obs;

  Future<void>? _loading;

  /// Reads the settings, applying the chosen mode first if that is still due.
  Future<void> load() => _loading ??= _load().whenComplete(() {
        _loading = null;
      });

  Future<void> _load() async {
    final s = ffi.sessionId;
    final chosen = NearMode._parse(
        await bind.sessionGetOption(sessionId: s, arg: NearMode._option));
    final applied =
        await bind.sessionGetOption(sessionId: s, arg: NearMode._appliedOption);
    if (chosen != NearMode.custom && applied != chosen) {
      await setMode(chosen);
    }
    await _read();
    mode.value = chosen;
  }

  Future<void> _read() async {
    final s = ffi.sessionId;
    final q = await bind.sessionGetCustomImageQuality(sessionId: s);
    final preset = await bind.sessionGetImageQuality(sessionId: s);
    if (preset == kRemoteImageQualityCustom && q != null && q.isNotEmpty) {
      quality.value = q[0].toDouble();
    } else {
      // What the presets of the original toolbar amount to, see BR_BEST,
      // BR_BALANCED and BR_SPEED in codec.rs. The host doubles this percentage.
      quality.value = switch (preset) {
        kRemoteImageQualityBest => 75,
        kRemoteImageQualityLow => 25,
        _ => 34,
      };
    }
    fps.value = double.tryParse(
            await bind.sessionGetOption(sessionId: s, arg: 'custom-fps') ??
                '') ??
        kDefaultFps;
    trueColor.value = await _toggle('i444') && _codecHas444(await _codec());
    sound.value = !await _toggle('disable-audio');
    fit.value = await bind.sessionGetViewStyle(sessionId: s) !=
        kRemoteViewStyleOriginal;
    stats.value = await _toggle('show-quality-monitor');
  }

  Future<bool> _toggle(String name) async =>
      await bind.sessionGetToggleOption(sessionId: ffi.sessionId, arg: name) ==
      true;

  Future<void> _set(String name, String value) => bind.sessionPeerOption(
      sessionId: ffi.sessionId, name: name, value: value);

  Future<void> setMode(String m) async {
    final p = NearMode.presets[m];
    if (p == null) return;
    mode.value = m;
    quality.value = p.quality.toDouble();
    fps.value = p.fps.toDouble();
    final s = ffi.sessionId;
    await bind.sessionSetCustomImageQuality(sessionId: s, value: p.quality);
    await bind.sessionSetCustomFps(sessionId: s, fps: p.fps);
    await _setTrueColor(p.trueColor);
    await _set(NearMode._option, m);
    await _set(NearMode._appliedOption, m);
  }

  Future<void> _setByHand() async {
    if (mode.value == NearMode.custom) return;
    mode.value = NearMode.custom;
    await _set(NearMode._option, NearMode.custom);
  }

  Future<void> setQuality(double v) async {
    quality.value = v;
    await bind.sessionSetCustomImageQuality(
        sessionId: ffi.sessionId, value: v.round());
    await _setByHand();
  }

  Future<void> setFps(double v) async {
    fps.value = v;
    await bind.sessionSetCustomFps(sessionId: ffi.sessionId, fps: v.round());
    await _setByHand();
  }

  Future<void> toggleTrueColor() async {
    await _setTrueColor(!trueColor.value);
    await _setByHand();
  }

  Future<String> _codec() async =>
      await bind.sessionGetOption(
          sessionId: ffi.sessionId, arg: kOptionCodecPreference) ??
      '';

  static bool _codecHas444(String codec) => codec == 'vp9' || codec == 'av1';

  static const _codecBefore444 = 'nearpc-codec-before-444';

  /// Full color needs VP9 or AV1: the hardware codecs that are otherwise
  /// preferred only carry 4:2:0.
  Future<void> _setTrueColor(bool on) async {
    final s = ffi.sessionId;
    final codec = await _codec();
    var changed = false;
    if (on && !_codecHas444(codec)) {
      await _set(_codecBefore444, codec.isEmpty ? 'auto' : codec);
      await _set(kOptionCodecPreference, 'vp9');
      changed = true;
    } else if (!on) {
      final before =
          await bind.sessionGetOption(sessionId: s, arg: _codecBefore444) ?? '';
      if (before.isNotEmpty) {
        await _set(kOptionCodecPreference, before);
        await _set(_codecBefore444, '');
        changed = true;
      }
    }
    if (await _toggle('i444') != on) {
      await bind.sessionToggleOption(sessionId: s, value: 'i444');
      changed = true;
    }
    trueColor.value = on;
    if (changed) await bind.sessionChangePreferCodec(sessionId: s);
  }

  Future<void> toggleSound() async {
    await bind.sessionToggleOption(
        sessionId: ffi.sessionId, value: 'disable-audio');
    sound.value = !await _toggle('disable-audio');
  }

  Future<void> toggleFit() async {
    fit.value = !fit.value;
    await bind.sessionSetViewStyle(
        sessionId: ffi.sessionId,
        value: fit.value ? kRemoteViewStyleAdaptive : kRemoteViewStyleOriginal);
    ffi.canvasModel.updateViewStyle();
  }

  Future<void> toggleStats() async {
    await bind.sessionToggleOption(
        sessionId: ffi.sessionId, value: 'show-quality-monitor');
    await ffi.qualityMonitorModel.checkShowQualityMonitor(ffi.sessionId);
    stats.value = ffi.qualityMonitorModel.show;
  }

  /// Puts what was measured in the last minutes on the clipboard.
  Future<void> copyStats() async {
    final monitor = ffi.qualityMonitorModel;
    final data = monitor.data;
    await Clipboard.setData(ClipboardData(
        text: monitor.log.report(
      version: await bind.mainGetVersion(),
      mode: kNearModeNames[mode.value] ?? 'tự chỉnh',
      codec: [data.codecFormat, data.chroma].nonNulls.join(' '),
      wanted: fps.value.round(),
    )));
    showToast('Đã chép số đo của ${monitor.log.samples.length} giây gần nhất');
  }

  void togglePanel() {
    panel.value = !panel.value;
    menus.value = false;
    // Some settings can also be changed from the menus or by shortcut.
    if (panel.value) load();
  }

  void openMenus() {
    panel.value = false;
    menus.value = true;
  }

  String get name {
    final alias = bind.mainGetPeerOptionSync(id: ffi.id, key: 'alias');
    if (alias.isNotEmpty) return alias;
    final host = ffi.ffiModel.pi.hostname;
    return host.isNotEmpty ? host : formatID(ffi.id);
  }

  int get _shownFps => (ffi.qualityMonitorModel.data.fps ?? '')
      .split(' ')
      .map((v) => int.tryParse(v) ?? 0)
      .fold(0, (a, b) => a > b ? a : b);

  String get fpsText =>
      ffi.qualityMonitorModel.data.fps == null ? '' : '$_shownFps FPS';

  String get lagText {
    final lag = ffi.qualityMonitorModel.data.lagMs;
    return lag == null ? '' : '$lag ms';
  }

  /// Frame rate and delay. A still screen sends no frames, which is not a fault.
  String get statusText =>
      fpsText.isEmpty || lagText.isEmpty ? fpsText : '$fpsText, trễ $lagText';

  Future<void> disconnect() async {
    if (await showConnEndAuditDialogCloseCanceled(ffi: ffi)) return;
    closeConnection(id: ffi.id);
  }

  void sendFile(BuildContext context) {
    connect(context, ffi.id,
        isFileTransfer: true,
        loginMethod: bind.sessionGetCommonSync(
                sessionId: ffi.sessionId, key: 'login_method', param: '') ??
            '',
        connToken: bind.sessionGetConnToken(sessionId: ffi.sessionId));
  }
}

class NearSessionPanel extends StatelessWidget {
  final NearSession near;

  /// Whether to lead to the menus from here.
  final bool menus;
  const NearSessionPanel(this.near, {Key? key, this.menus = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) => Obx(() => NearControlPanel(
        quality: near.quality.value,
        fps: near.fps.value,
        onQuality: (v) => near.quality.value = v,
        onQualityEnd: near.setQuality,
        onFps: (v) => near.fps.value = v,
        onFpsEnd: near.setFps,
        trueColor: near.trueColor.value,
        sound: near.sound.value,
        fit: near.fit.value,
        stats: near.stats.value,
        onTrueColor: near.toggleTrueColor,
        onSound: near.ffi.ffiModel.permissions['audio'] == false
            ? null
            : near.toggleSound,
        onFit: near.toggleFit,
        onStats: near.toggleStats,
        onCopyStats: near.copyStats,
        onMore: menus ? near.openMenus : null,
      ));
}

/// The modes in the bar of a session window.
class NearBarMode extends StatelessWidget {
  final NearSession near;
  const NearBarMode(this.near, {Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < 560) return const SizedBox.shrink();
    return Obx(() => NearSegment<String>(
        items: kNearModeNames,
        tooltips: kNearModeTips,
        value: near.mode.value,
        onChanged: near.ffi.ffiModel.pi.isSet.isTrue ? near.setMode : null));
  }
}

/// The name of the machine, with the frame rate and delay when there is room.
class NearBarTitle extends StatelessWidget {
  final NearSession near;
  final Widget name;
  const NearBarTitle(this.near, this.name, {Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // The name of a tab takes all the room it gets.
            Flexible(child: IntrinsicWidth(child: name)),
            if (box.maxWidth > 300)
              ListenableBuilder(
                listenable: near.ffi.qualityMonitorModel,
                builder: (_, __) => Text(near.statusText,
                        maxLines: 1, style: Near.style(13, color: Near.text2))
                    .paddingOnly(left: 10),
              ),
          ],
        ),
      );
}

/// The buttons at the right of the bar of a session window.
class NearBarActions extends StatelessWidget {
  final NearSession near;

  /// Shown when the machine has more than one monitor.
  final Widget? monitor;
  const NearBarActions(this.near, {Key? key, this.monitor}) : super(key: key);

  @override
  Widget build(BuildContext context) => Obx(() {
        final ready = near.ffi.ffiModel.pi.isSet.isTrue;
        Widget icon(NearIcons i, String tip, VoidCallback on,
                {bool active = false}) =>
            NearIconButton(
                icon: i,
                tooltip: tip,
                onTap: ready ? on : null,
                height: 34,
                radius: 9,
                active: active);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon(NearIcons.sliders, 'Hình ảnh và âm thanh', near.togglePanel,
                active: near.panel.isTrue),
            if (monitor != null && ready) monitor!,
            icon(NearIcons.send, 'Gửi file', () => near.sendFile(context)),
            icon(NearIcons.expand, 'Toàn màn hình',
                () => stateGlobal.setFullscreen(true)),
            const SizedBox(width: 8),
            NearPrimaryButton(
                label: 'Ngắt',
                onTap: near.disconnect,
                height: 30,
                padding: 14,
                radius: 9,
                fontSize: 13),
          ],
        );
      });
}

/// The numbers behind the frame rate and the delay, to tell where a slow
/// connection is slow.
class NearStats extends StatelessWidget {
  final QualityMonitorData data;
  const NearStats(this.data, {Key? key}) : super(key: key);

  static Widget _row(String name, String? value, [String unit = '']) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Row(children: [
          Expanded(child: Text(name, style: Near.style(12, color: Near.text2))),
          Text(value == null || value.isEmpty ? '-' : '$value$unit',
              style: Near.style(12, weight: FontWeight.w600)),
        ]),
      );

  /// Tenths of a millisecond.
  static String? _ms(int? v) => v == null || v == 0
      ? null
      : (v / 10).toStringAsFixed(1).replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final near = data.near;
    final speed = double.tryParse(data.speed?.replaceAll('kB/s', '') ?? '');
    final target = int.tryParse(data.targetBitrate ?? '');
    return Container(
      width: 176,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 9),
      // No blur: this stays over a moving picture.
      decoration: BoxDecoration(
        color: const Color(0xC20B2A74),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x3DFFFFFF)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _row('Khung hình', data.fps, ' FPS'),
          _row('Máy kia nén', _ms(near['encode']), ' ms'),
          _row('Mạng', data.delay, ' ms'),
          _row('Chờ giải mã', data.queueMs, ' ms'),
          _row('Giải mã', _ms(near['decode']) ?? data.decodeMs, ' ms'),
          _row(
              'Đang nhận',
              speed == null ? null : (speed * 8 / 1024).toStringAsFixed(1),
              ' Mb/s'),
          _row(
              'Mức đặt',
              target == null ? null : (target / 1024).toStringAsFixed(1),
              ' Mb/s'),
          _row('Cỡ hình', near['picture']?.toString(), '%'),
          _row('Kiểu nén', [data.codecFormat, data.chroma].nonNulls.join(' ')),
        ],
      ),
    );
  }
}
