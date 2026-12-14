/// A browser has no safe place for a key, so this is never reached there.
Future<(int, String)> postJson(
  Uri address, {
  required Map<String, String> headers,
  required Object body,
  required Duration timeout,
}) => throw UnsupportedError('Plans are only made in the iPhone and Mac apps.');
