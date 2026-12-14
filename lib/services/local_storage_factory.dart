import 'local_storage_stub.dart'
    if (dart.library.js_interop) 'local_storage_web.dart'
    as impl;

String? localStorageRead(String key) => impl.localStorageRead(key);

void localStorageWrite(String key, String value) =>
    impl.localStorageWrite(key, value);

void localStorageRemove(String key) => impl.localStorageRemove(key);

void logErrorToConsole(String message) => impl.logErrorToConsole(message);
