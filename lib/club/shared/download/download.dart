// Saves a text file for the user: a browser download on the web; on other
// platforms the caller falls back (e.g. copies the text).
export 'download_stub.dart' if (dart.library.js_interop) 'download_web.dart';
