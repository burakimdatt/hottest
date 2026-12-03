import 'dart:io';

import 'package:hottest/src/project/paths.dart';

/// The size the cache keeps to, unless `hottest cache max-size` set another.
const defaultMaxCacheBytes = 5 << 30;

/// The setting of `hottest cache max-size`, kept in the cache it limits.
File get _maxSizeFile => File('$cacheRoot/max_size');

const _cacheUsage = '''
Usage: hottest cache                    Show where the cache is and its size.
       hottest cache clean              Delete the cache.
       hottest cache max-size [size]    Show or set the size it keeps to,
                                        like 2GB or 500MB.
''';

/// `hottest cache [clean | max-size [size]]`.
int cacheCommand(List<String> args) {
  switch (args) {
    case []:
      final root = Directory(cacheRoot);
      stdout.writeln('${root.path}, at most ${formatSize(maxCacheBytes)}');
      if (!root.existsSync()) {
        stdout.writeln('  empty');
        return 0;
      }
      for (final dir in root.listSync().whereType<Directory>().toList()..sort((a, b) => a.path.compareTo(b.path))) {
        stdout.writeln(
          '  ${formatSize(bytesIn(dir)).padLeft(9)}  ${dir.uri.pathSegments.lastWhere((s) => s.isNotEmpty)}',
        );
      }
      stdout.writeln('  ${formatSize(bytesIn(root)).padLeft(9)}  in all');
      return 0;
    case ['clean']:
      final root = Directory(cacheRoot);
      final freed = root.existsSync() ? bytesIn(root) : 0;
      if (root.existsSync()) {
        for (final entity in root.listSync()) {
          if (entity.path != _maxSizeFile.path) {
            entity.deleteSync(recursive: true);
          }
        }
      }
      stdout.writeln('Deleted ${formatSize(freed)} in ${root.path}');
      return 0;
    case ['max-size']:
      stdout.writeln(formatSize(maxCacheBytes));
      return 0;
    case ['max-size', final size]:
      final bytes = parseSize(size);
      if (bytes == null) {
        stderr.writeln('$size is no size, give it like 2GB or 500MB.');
        return 64;
      }
      _maxSizeFile.parent.createSync(recursive: true);
      _maxSizeFile.writeAsStringSync('$bytes');
      final packages = Directory('$cacheRoot/packages');
      if (packages.existsSync()) {
        keepRecentPackageKernels(packages, maxBytes: packageKernelBudget());
      }
      stdout.writeln('The cache keeps to ${formatSize(bytes)} now.');
      return 0;
    default:
      stderr.write(_cacheUsage);
      return 64;
  }
}

/// The size the cache keeps to.
int get maxCacheBytes {
  try {
    return int.parse(_maxSizeFile.readAsStringSync().trim());
  } on Object {
    return defaultMaxCacheBytes;
  }
}

/// What the package kernels may take: the rest of the cache stays small, a
/// few kernels of the project and the analysis helper, so they give way.
int packageKernelBudget() {
  final root = Directory(cacheRoot);
  if (!root.existsSync()) {
    return maxCacheBytes;
  }
  final others = [
    for (final entity in root.listSync())
      if (entity is Directory && !entity.path.endsWith('packages')) bytesIn(entity),
  ];
  return maxCacheBytes - others.fold(0, (a, b) => a + b);
}

/// Deletes the least recently used package kernels beyond [maxBytes].
void keepRecentPackageKernels(Directory directory, {required int maxBytes}) {
  final kernels = directory.listSync().whereType<File>().where((it) => it.path.endsWith('.dilp')).toList()
    ..sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
  var bytes = 0;
  for (final kernel in kernels) {
    bytes += kernel.lengthSync();
    if (bytes > maxBytes) {
      kernel.deleteSync();
      final libraries = File('${kernel.path}.libraries');
      if (libraries.existsSync()) {
        libraries.deleteSync();
      }
    }
  }
}

int bytesIn(Directory directory) {
  var bytes = 0;
  for (final file in directory.listSync(recursive: true).whereType<File>()) {
    bytes += file.lengthSync();
  }
  return bytes;
}

/// `2GB`, `500MB`, `1.5G`, `800k` or plain bytes, in powers of 1024.
int? parseSize(String size) {
  final match = RegExp(r'^\s*(\d+(?:\.\d+)?)\s*([kmgt]?)i?b?\s*$', caseSensitive: false).firstMatch(size);
  if (match == null) {
    return null;
  }
  // '' finds itself at 0 in any string, plain bytes are unit 0.
  final unit = ' kmgt'.indexOf(match.group(2)!.toLowerCase().padLeft(1));
  return (double.parse(match.group(1)!) * (1 << (10 * unit))).round();
}

String formatSize(int bytes) {
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return unit == 0 ? '$bytes B' : '${value.toStringAsFixed(value < 10 ? 1 : 0)} ${units[unit]}';
}
