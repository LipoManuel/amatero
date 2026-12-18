/// Not available outside the web. Returns false so the caller can fall back.
Future<bool> downloadTextFile(
  String fileName,
  String content, {
  String mimeType = 'text/plain',
}) async => false;
