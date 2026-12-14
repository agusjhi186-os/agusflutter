import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('localStorage')
external JSObject get _localStorage;

@JS('console')
external JSObject get _console;

String? localStorageRead(String key) {
  final value = _localStorage.callMethod('getItem'.toJS, key.toJS);
  if (value == null || !value.isA<JSString>()) return null;
  return (value as JSString).toDart;
}

void localStorageWrite(String key, String value) {
  _localStorage.callMethod('setItem'.toJS, key.toJS, value.toJS);
}

void localStorageRemove(String key) {
  _localStorage.callMethod('removeItem'.toJS, key.toJS);
}

void logErrorToConsole(String message) {
  // console.error agar detail error asli terlihat di DevTools browser.
  _console.callMethod('error'.toJS, message.toJS);
}
