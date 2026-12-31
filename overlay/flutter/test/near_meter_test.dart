import 'package:flutter_hbb/desktop/widgets/near/near_meter.dart';
import 'package:flutter_test/flutter_test.dart';

NearSample _sample(int second, Map<String, int> near, {int fps = 144}) =>
    NearSample.of(
        DateTime(2026, 1, 1, 9, 0, 0).add(Duration(seconds: second)), near,
        fps: fps, network: 5, queue: 0, mbps: 24);

const _good = {
  'sent_fps': 144,
  'asked_fps': 144,
  'limit_fps': 144,
  'encode': 40,
  'deliver': 5,
  'decode': 52,
  'show': 6,
  'worst': 90,
  'gap': 120,
  'on_gpu': 1,
  'picture': 100,
};

void main() {
  test('the part that holds the frame rate back is named', () {
    String cause(Map<String, int> v) =>
        _sample(0, {..._good, ...v}, fps: 90).cause(144);
    expect(cause({'limit_fps': 100, 'asked_fps': 100}), 'máy này giải mã');
    expect(cause({'asked_fps': 72, 'sent_fps': 72}), 'mạng');
    expect(cause({'sent_fps': 100, 'encode': 95}), 'máy kia nén hình');
    expect(cause({'sent_fps': 100, 'deliver': 60}), 'mạng');
    expect(cause({'sent_fps': 90}), 'game ra ít khung hơn');
    expect(cause({}), 'mạng');
  });

  test('the report counts the slow seconds and lists the worst', () {
    final log = NearLog();
    for (var i = 0; i < 700; i++) {
      log.add(i % 100 == 50
          ? _sample(i, {..._good, 'limit_fps': 90, 'decode': 110}, fps: 80)
          : _sample(i, _good));
    }
    log.add(_sample(700, {}, fps: 1)); // nothing moved
    expect(log.samples.length, NearLog.seconds);
    final text = log.report(
        version: '1.5.5-9', mode: 'Game', codec: 'H265 4:2:0', wanted: 144);
    expect(text, contains('599 giây có chuyển động'));
    expect(text, contains('6 giây dưới 90% mức đặt, do máy này giải mã 6'));
    expect(text, contains('giải mã 11, hiện 0,6, chậm nhất 9,0, hình 100%'));
    expect(text, contains('giải mã 5,3 / 5,2 ms'));
    expect('\n'.allMatches(text).length, 14);
  });

  test('a smaller picture is recognized by its bytes', () {
    expect(nearPictureSize(1440 * 810 * 4, 1920, 1080), (1440, 810));
    expect(nearPictureSize(682 * 384 * 4, 1366, 768), (682, 384));
    expect(nearPictureSize(1920 * 1080 * 4, 1920, 1080), (1920, 1080));
  });

  test('a session without motion says so', () {
    expect(NearLog().report(version: '1', mode: 'Game', codec: '', wanted: 144),
        contains('Chưa có giây nào'));
  });
}
