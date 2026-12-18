import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Opens [uri] from the browser. Must run inside the tap handler (no await
/// before it), or the browser treats it as a pop-up and blocks it.
Future<bool> openLink(Uri uri, {String? youtubeId}) async {
  if (youtubeId != null && _isIosHomeScreenApp()) {
    _openYoutubeApp(youtubeId, uri);
    return true;
  }
  _clickAnchor(uri.toString(), target: '_blank');
  return true;
}

/// A real link click: the browser opens it as if the user clicked an <a>,
/// which pop-up blockers allow, unlike some window.open() calls.
void _clickAnchor(String href, {String? target}) {
  final anchor = web.HTMLAnchorElement()
    ..href = href
    ..rel = 'noopener noreferrer'
    ..style.display = 'none';
  if (target != null) anchor.target = target;
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
}

/// The app was added to the iPhone/iPad home screen ("standalone").
/// There, a new-tab link opens an in-app Safari sheet; YouTube then jumps to
/// its own app and the sheet stays behind as an empty white page.
bool _isIosHomeScreenApp() {
  final nav = web.window.navigator;
  final ua = nav.userAgent;
  final ios =
      RegExp('iPhone|iPad|iPod').hasMatch(ua) ||
      (ua.contains('Macintosh') && nav.maxTouchPoints > 1);
  if (!ios) return false;
  final standalone =
      _navigatorStandalone == true ||
      web.window.matchMedia('(display-mode: standalone)').matches;
  return standalone;
}

@JS('navigator.standalone')
external bool? get _navigatorStandalone;

/// Opens the YouTube app directly (no Safari sheet). If the app is not
/// installed nothing leaves the page, so after a moment the video opens on
/// the YouTube website instead.
void _openYoutubeApp(String id, Uri webUri) {
  var left = false;
  void markLeft(web.Event _) {
    if (web.document.visibilityState == 'hidden') left = true;
  }

  final onVisibility = markLeft.toJS;
  final onPageHide = ((web.Event _) => left = true).toJS;
  web.document.addEventListener('visibilitychange', onVisibility);
  web.window.addEventListener('pagehide', onPageHide);

  _clickAnchor('youtube://www.youtube.com/watch?v=$id');

  Timer(const Duration(milliseconds: 1500), () {
    web.document.removeEventListener('visibilitychange', onVisibility);
    web.window.removeEventListener('pagehide', onPageHide);
    if (!left && web.document.visibilityState == 'visible') {
      // Not a tap any more, so no new tab (it would be blocked): open it
      // in place. On a home-screen app iOS shows it in a Safari sheet.
      _clickAnchor(webUri.toString());
    }
  });
}
