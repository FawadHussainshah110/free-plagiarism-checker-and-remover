import 'package:flutter/material.dart';

class AppDocument {
  final String name;
  final String path;
  final String content;
  final List<String> paragraphs;

  AppDocument({
    required this.name,
    required this.path,
    required this.content,
    required this.paragraphs,
  });

  factory AppDocument.empty() => AppDocument(name: '', path: '', content: '', paragraphs: []);
}

class DocumentFingerprint {
  final int hash;
  final int position; // character offset in document
  final int length;   // character length of N-gram

  DocumentFingerprint({
    required this.hash,
    required this.position,
    required this.length,
  });

  @override
  String toString() => 'Fingerprint(hash: $hash, pos: $position, len: $length)';
}

class PlagiarismMatch {
  final String sourceName;
  final String sourceText;
  final String matchingText;
  final int startIndex; // inclusive
  final int endIndex;   // exclusive
  final double similarityScore;
  final String? sourceUrl;

  PlagiarismMatch({
    required this.sourceName,
    required this.sourceText,
    required this.matchingText,
    required this.startIndex,
    required this.endIndex,
    required this.similarityScore,
    this.sourceUrl,
  });
}

enum PlagiarismBracket {
  blue,   // 0%
  green,  // 1-24%
  yellow, // 25-49%
  orange, // 50-74%
  red     // 75-100%
}

class PlagiarismReport {
  final String originalText;
  final double overallSimilarity; // 0.0 to 100.0
  final List<PlagiarismMatch> matches;
  final PlagiarismBracket bracket;

  PlagiarismReport({
    required this.originalText,
    required this.overallSimilarity,
    required this.matches,
    required this.bracket,
  });

  static PlagiarismBracket getBracketForScore(double score) {
    if (score == 0.0) return PlagiarismBracket.blue;
    if (score < 25.0) return PlagiarismBracket.green;
    if (score < 50.0) return PlagiarismBracket.yellow;
    if (score < 75.0) return PlagiarismBracket.orange;
    return PlagiarismBracket.red;
  }

  static Color getColorForBracket(PlagiarismBracket bracket) {
    switch (bracket) {
      case PlagiarismBracket.blue:
        return const Color(0xFF2196F3); // Blue
      case PlagiarismBracket.green:
        return const Color(0xFF4CAF50); // Green
      case PlagiarismBracket.yellow:
        return const Color(0xFFFFEB3B); // Yellow
      case PlagiarismBracket.orange:
        return const Color(0xFFFF9800); // Orange
      case PlagiarismBracket.red:
        return const Color(0xFFF44336); // Red
    }
  }
}

class SynonymAlternative {
  final String word;
  final double score;

  SynonymAlternative({
    required this.word,
    required this.score,
  });

  factory SynonymAlternative.fromJson(Map<String, dynamic> json) {
    return SynonymAlternative(
      word: json['word'] as String? ?? '',
      score: (json['score'] as num? ?? 0).toDouble(),
    );
  }
}
