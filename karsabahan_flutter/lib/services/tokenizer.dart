import 'dart:convert';

/// Port of Tokenizer.ts — domain prefix + vocab lookup + pad/truncate to SEQ_LENGTH=16
class Tokenizer {
  static const int _seqLength = 16;
  static const String _unk = '<UNK>';
  static const String _pad = '<PAD>';

  static Map<String, int>? _vocab;

  static bool get isReady => _vocab != null;

  /// Load vocab.json string. Call once at app startup.
  static void init(String vocabJson) {
    final raw = jsonDecode(vocabJson) as Map<String, dynamic>;
    _vocab = raw.map((k, v) => MapEntry(k, v as int));
  }

  static String domainPrefix(String domain) {
    switch (domain) {
      case 'Elektronika': return 'elec_';
      case 'Mekanik': return 'mek_';
      case 'Kimia': return 'kim_';
      default: return '';
    }
  }

  /// Tokenize text to int32 sequence of length SEQ_LENGTH.
  /// Mirrors Python tokenizer exactly: domain prefix, lowercase, strip non-ASCII.
  static List<int> tokenize(String text, {String domain = 'Elektronika'}) {
    assert(_vocab != null, 'Call Tokenizer.init(vocabJson) first');

    final prefix = domainPrefix(domain);
    // Strip non-ASCII, lowercase — mirrors Python's regex
    final cleaned = '$prefix${text.toLowerCase().replaceAll(RegExp(r'[^\x00-\x7F]'), '')}';
    final words = cleaned
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    final unkIdx = _vocab![_unk] ?? 1;
    final padIdx = _vocab![_pad] ?? 0;

    final indices = words.map((w) => _vocab![w] ?? unkIdx).toList();

    // Truncate or pad to _seqLength
    if (indices.length >= _seqLength) {
      return indices.sublist(0, _seqLength);
    }
    return [...indices, ...List.filled(_seqLength - indices.length, padIdx)];
  }
}
