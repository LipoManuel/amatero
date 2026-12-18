// Opens a link outside the app: a real <a target="_blank"> click on the web
// (the YouTube app on an iPhone home-screen app), the external app on phones
// and desktop builds.
export 'open_link_io.dart' if (dart.library.js_interop) 'open_link_web.dart';
