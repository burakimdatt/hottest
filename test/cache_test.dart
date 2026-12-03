import 'dart:io';

import 'package:hottest/src/cli/cache.dart';
import 'package:test/test.dart';

void main() {
  test('a size takes a unit of 1024s, with or without B and i', () {
    expect(parseSize('500'), 500);
    expect(parseSize('800k'), 800 * 1024);
    expect(parseSize('500MB'), 500 << 20);
    expect(parseSize('2GB'), 2 << 30);
    expect(parseSize('2 GiB'), 2 << 30);
    expect(parseSize('1.5g'), 3 << 29);
    expect(parseSize('two'), isNull);
    expect(parseSize('-1GB'), isNull);
  });

  test('a size prints in its largest unit', () {
    expect(formatSize(512), '512 B');
    expect(formatSize(3 << 29), '1.5 GB');
    expect(formatSize(500 << 20), '500 MB');
  });

  test('the least recently used package kernels go first, with their lists', () {
    final dir = Directory.systemTemp.createTempSync('hottest_cache_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final now = DateTime.now();
    for (final (name, age) in [('old', 3), ('mid', 2), ('new', 1)]) {
      File('${dir.path}/$name.dilp')
        ..writeAsBytesSync(List.filled(100, 0))
        ..setLastModifiedSync(now.subtract(Duration(hours: age)));
      File('${dir.path}/$name.dilp.libraries').writeAsStringSync('package:$name/$name.dart');
    }

    keepRecentPackageKernels(dir, maxBytes: 250);

    expect(dir.listSync().map((it) => it.uri.pathSegments.last).toSet(), {
      'mid.dilp',
      'mid.dilp.libraries',
      'new.dilp',
      'new.dilp.libraries',
    });
  });
}
