// The last minutes of a session in numbers, to tell which part of the way holds
// the frame rate back. No widgets here.

/// A second of a session. Times are in milliseconds.
class NearSample {
  final DateTime at;

  /// Frames shown, frames the other machine sent, and frames asked for.
  final int fps, sent, asked;

  /// What decoding here allows for.
  final int limit;

  final double encode, deliver, network, gap, queue, decode, show, worst;
  final int picture;
  final bool onGpu;
  final double mbps;

  const NearSample({
    required this.at,
    this.fps = 0,
    this.sent = 0,
    this.asked = 0,
    this.limit = 0,
    this.encode = 0,
    this.deliver = 0,
    this.network = 0,
    this.gap = 0,
    this.queue = 0,
    this.decode = 0,
    this.show = 0,
    this.worst = 0,
    this.picture = 100,
    this.onGpu = false,
    this.mbps = 0,
  });

  /// Builds a sample from the values that src/near_meter.rs and the other
  /// machine name.
  factory NearSample.of(DateTime at, Map<String, int> near,
      {required int fps,
      required double network,
      required double queue,
      required double mbps}) {
    int n(String name) => near[name] ?? 0;
    double ms(String name) => n(name) / 10;
    return NearSample(
      at: at,
      fps: fps,
      sent: n('sent_fps'),
      asked: n('asked_fps'),
      limit: n('limit_fps'),
      encode: ms('encode'),
      deliver: ms('deliver'),
      network: network,
      gap: ms('gap'),
      queue: queue,
      decode: ms('decode'),
      show: ms('show'),
      worst: ms('worst'),
      picture: near['picture'] ?? 100,
      onGpu: n('on_gpu') == 1,
      mbps: mbps,
    );
  }

  /// Whether enough was going on to judge the frame rate at all.
  bool get moving => fps >= 25;

  bool slow(int wanted) => moving && fps * 10 < wanted * 9;

  /// What most likely kept this second below [wanted] frames.
  String cause(int wanted) {
    if (limit > 0 && limit * 20 < wanted * 19) return 'máy này giải mã';
    if (asked == 0) return 'không rõ';
    if (asked * 20 < wanted * 19) return 'mạng';
    if (sent * 10 < asked * 9) {
      final frame = 1000 / asked;
      if (encode > frame * 0.9) return 'máy kia nén hình';
      if (deliver > frame * 0.5) return 'mạng';
      return 'game ra ít khung hơn';
    }
    return 'mạng';
  }
}

/// The size of a picture of [bytes] bytes, for a display of [width] times
/// [height]. Mirrors the steps in src/near_scale.rs.
(int, int) nearPictureSize(int bytes, int width, int height) {
  for (final percent in const [75, 50]) {
    final w = (width * percent ~/ 100) & ~1, h = (height * percent ~/ 100) & ~1;
    if (bytes == w * h * 4) return (w, h);
  }
  return (width, height);
}

class NearLog {
  static const seconds = 600;
  final _samples = <NearSample>[];

  List<NearSample> get samples => List.unmodifiable(_samples);

  void add(NearSample s) {
    _samples.add(s);
    if (_samples.length > seconds) _samples.removeAt(0);
  }

  static String _n(double v) =>
      (v >= 10 || v == 0 ? v.round().toString() : v.toStringAsFixed(1))
          .replaceAll('.', ',');

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// The average, and the value that one second in twenty is worse than.
  static String _spread(List<NearSample> all, double Function(NearSample) of,
      {bool lowIsBad = false}) {
    final v = all.map(of).toList()..sort();
    final mean = v.reduce((a, b) => a + b) / v.length;
    final edge = (v.length * 0.05).floor();
    return '${_n(mean)} / ${_n(lowIsBad ? v[edge] : v[v.length - 1 - edge])}';
  }

  /// Names neither machine, so that it can be passed on as it is.
  String report(
      {required String version,
      required String mode,
      required String codec,
      required int wanted}) {
    final moving = _samples.where((s) => s.moving).toList();
    final head = 'Số đo NearPC $version, ${_samples.length} giây, '
        'chế độ $mode, $codec, đặt $wanted FPS';
    if (moving.isEmpty) return '$head\nChưa có giây nào hình chuyển động.';
    String of(double Function(NearSample) f) => _spread(moving, f);
    final gpu = moving.where((s) => s.onGpu).length * 2 > moving.length;
    final slow = moving.where((s) => s.slow(wanted)).toList();
    final causes = <String, int>{};
    for (final s in slow) {
      causes.update(s.cause(wanted), (n) => n + 1, ifAbsent: () => 1);
    }
    final ranked = causes.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final worst = [...slow]..sort((a, b) => a.fps.compareTo(b.fps));
    return [
      head,
      '${moving.length} giây có chuyển động, ghi trung bình / 5% tệ nhất',
      'FPS hiện: ${_spread(moving, (s) => s.fps.toDouble(), lowIsBad: true)}',
      'Máy kia: gửi ${_spread(moving, (s) => s.sent.toDouble(), lowIsBad: true)} FPS, '
          'nén ${of((s) => s.encode)} ms, giao ${of((s) => s.deliver)} ms',
      'Mạng: ${of((s) => s.network)} ms, khoảng trống ${of((s) => s.gap)} ms, '
          'nhận ${of((s) => s.mbps)} Mb/s',
      'Máy này: chờ ${of((s) => s.queue)} ms, giải mã ${of((s) => s.decode)} ms, '
          'hiện ${of((s) => s.show)} ms, khung chậm nhất ${of((s) => s.worst)} ms, '
          '${gpu ? 'hình ở card đồ họa' : 'hình qua CPU'}',
      'Cỡ hình: ${_spread(moving, (s) => s.picture.toDouble(), lowIsBad: true)}%',
      if (slow.isEmpty)
        'Không giây nào dưới 90% mức đặt.'
      else ...[
        '${slow.length} giây dưới 90% mức đặt, do '
            '${ranked.map((e) => '${e.key} ${e.value}').join(', ')}',
        'Các giây tệ nhất:',
        for (final s in worst.take(8))
          '${_two(s.at.hour)}:${_two(s.at.minute)}:${_two(s.at.second)} '
              '${s.fps} FPS (gửi ${s.sent}, xin ${s.asked}, giới hạn ${s.limit}), '
              'nén ${_n(s.encode)}, giao ${_n(s.deliver)}, mạng ${_n(s.network)}, '
              'trống ${_n(s.gap)}, chờ ${_n(s.queue)}, giải mã ${_n(s.decode)}, '
              'hiện ${_n(s.show)}, chậm nhất ${_n(s.worst)}, hình ${s.picture}%: '
              '${s.cause(wanted)}',
      ],
    ].join('\n');
  }
}
