/// The longest a title can be.
const maxTitleLength = 120;

/// The longest a note or description can be.
const maxNoteLength = 1000;

/// What is wrong with a title, or null when it is fine.
String? titleProblem(String value) {
  final text = value.trim();
  if (text.isEmpty) return 'Give it a name.';
  return _lengthProblem(text, maxTitleLength);
}

/// What is wrong with an optional note, or null when it is fine.
String? noteProblem(String value) =>
    _lengthProblem(value.trim(), maxNoteLength);

String? _lengthProblem(String text, int limit) => text.length > limit
    ? 'That is ${text.length} characters. Shorten it to $limit.'
    : null;

/// Cuts [text] at a word so it fits [limit], and shows that it was cut.
String shorten(String text, int limit) {
  if (text.length <= limit) return text;
  final cut = text.substring(0, limit - 1);
  final space = cut.lastIndexOf(' ');
  return '${(space > 0 ? cut.substring(0, space) : cut).trimRight()}…';
}
