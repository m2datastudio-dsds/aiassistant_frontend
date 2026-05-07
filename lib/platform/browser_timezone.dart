import 'browser_timezone_stub.dart'
    if (dart.library.html) 'browser_timezone_web.dart' as impl;

String? browserTimeZone() => impl.browserTimeZone();
