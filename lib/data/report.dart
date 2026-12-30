import 'package:flutter/foundation.dart';

/// Reports something that went wrong while [doing] something, without stopping
/// the app. A service that collects crashes could be added here.
void reportProblem(String doing, Object error, StackTrace stack) =>
    FlutterError.reportError(FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'LiftLog',
      context: ErrorDescription('while $doing'),
    ));
