import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Runs before the tests of every file.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // A tap that misses fails the test. It would only print a warning otherwise,
  // and go on checking whatever is on screen.
  WidgetController.hitTestWarningShouldBeFatal = true;
  await testMain();
}
