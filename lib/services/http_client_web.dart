import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;

// withCredentials membuat cookie sesi (connect.sid) ikut terkirim ke backend.
http.Client createHttpClient() => BrowserClient()..withCredentials = true;
