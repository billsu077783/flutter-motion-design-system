import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('component shader matches frozen optical source', () async {
    final result = await Process.run('dart', ['run', 'tool/generate_component_shader.dart', '--check']);
    expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
  });
}
