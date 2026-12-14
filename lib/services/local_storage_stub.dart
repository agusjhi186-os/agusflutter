// Fallback penyimpanan untuk platform non-web (mis. desktop/test).
// Data hanya bertahan selama proses berjalan.
final Map<String, String> _memory = <String, String>{};

String? localStorageRead(String key) => _memory[key];

void localStorageWrite(String key, String value) {
  _memory[key] = value;
}

void localStorageRemove(String key) {
  _memory.remove(key);
}

void logErrorToConsole(String message) {
  // Di platform non-web semua log keluar lewat stdout.
  // ignore: avoid_print
  print('[SoleVault][ERROR] $message');
}
