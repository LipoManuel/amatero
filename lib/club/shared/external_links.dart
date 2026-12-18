import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/planning.dart';
import 'open_link/open_link.dart';

/// Opens a link outside the app. Overridable in tests.
typedef UrlOpener = Future<bool> Function(Uri uri);

/// Web: a new browser tab (on an iPhone home-screen app, the YouTube app
/// directly). Phones and desktop builds: the YouTube app or the browser.
/// Returns false when nothing could open the link.
Future<bool> openExternally(Uri uri) =>
    openLink(uri, youtubeId: youtubeIdOf(uri.toString()));

final urlOpenerProvider = Provider<UrlOpener>((ref) => openExternally);

/// The link to open for an exercise video: a canonical YouTube watch URL
/// when the id can be read (youtu.be, watch?v=, /shorts/, m.youtube.com…),
/// otherwise the raw link as typed (with https:// added if missing).
Uri? videoUriOf(String? raw) {
  final text = raw?.trim() ?? '';
  if (text.isEmpty) return null;
  final withScheme = text.contains('://') ? text : 'https://$text';
  final id = youtubeIdOf(withScheme);
  if (id != null) return Uri.parse('https://www.youtube.com/watch?v=$id');
  return Uri.tryParse(withScheme);
}
