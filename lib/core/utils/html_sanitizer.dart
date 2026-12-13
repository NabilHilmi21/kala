/// Converts raw Moodle HTML snippets into readable plain text.
class HtmlSanitizer {
  const HtmlSanitizer._();

  static final RegExp _blockBreak = RegExp(
    r'<\s*br\s*/?>|</\s*(?:p|div|li|tr|h[1-6])\s*>',
    caseSensitive: false,
  );
  static final RegExp _tagPattern = RegExp(r'<[^>]+>');
  static final RegExp _numericEntity = RegExp(r'&#(\d+);');
  static final RegExp _hexEntity = RegExp(r'&#x([0-9a-fA-F]+);');
  static final RegExp _horizontalSpaces = RegExp(r'[ \t]+');
  static final RegExp _excessNewlines = RegExp(r'\n{3,}');

  static String toPlainText(String? html) {
    if (html == null || html.trim().isEmpty) return '';
    var text = html.replaceAll(_blockBreak, '\n');
    text = text.replaceAll(_tagPattern, ' ');
    text = text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&ndash;', '–')
        .replaceAll('&mdash;', '—');
    text = text.replaceAllMapped(_numericEntity, (m) {
      final code = int.tryParse(m.group(1)!);
      return (code != null && code >= 0 && code <= 0x10FFFF)
          ? String.fromCharCode(code)
          : m.group(0)!;
    });
    text = text.replaceAllMapped(_hexEntity, (m) {
      final code = int.tryParse(m.group(1)!, radix: 16);
      return (code != null && code >= 0 && code <= 0x10FFFF)
          ? String.fromCharCode(code)
          : m.group(0)!;
    });
    text = text
        .split('\n')
        .map((line) => line.replaceAll(_horizontalSpaces, ' ').trim())
        .join('\n');
    text = text.replaceAll(_excessNewlines, '\n\n');
    return text.trim();
  }
}
