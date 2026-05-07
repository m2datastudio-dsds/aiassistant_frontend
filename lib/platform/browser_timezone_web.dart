import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('Intl')
external JSObject? get _intl;

String? browserTimeZone() {
  try {
    final intl = _intl;
    if (intl == null || intl.typeofEquals('undefined')) return null;

    final dateTimeFormatCtor = intl.getProperty<JSAny?>('DateTimeFormat'.toJS);
    if (dateTimeFormatCtor == null || dateTimeFormatCtor.typeofEquals('undefined')) {
      return null;
    }

    final dateTimeFormat =
        (dateTimeFormatCtor as JSFunction).callAsConstructor<JSObject>();
    final resolvedOptions =
        dateTimeFormat.callMethod<JSObject>('resolvedOptions'.toJS);
    final timeZone = resolvedOptions.getProperty<JSString?>('timeZone'.toJS);
    final value = timeZone?.toDart.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  } catch (_) {
    return null;
  }
}
