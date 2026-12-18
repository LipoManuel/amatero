import 'package:web/web.dart' as web;

/// Full-page navigation to another app on the same site, e.g. /club/.
void goToPage(String path) => web.window.location.assign(path);
