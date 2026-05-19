class TextChunker {
  /// Splits a large string into paragraphs, then groups them into chunks
  /// where each chunk contains at most maxWords (default 350 to be safe under 400 words).
  /// This maintains structural paragraphs while optimizing for rate-limited serverless APIs.
  static List<String> chunkText(String text, {int maxWords = 350}) {
    if (text.trim().isEmpty) return [];

    // Split text into paragraphs
    final rawParagraphs = text.split(RegExp(r'\n\s*\n'));
    final List<String> chunks = [];
    final List<String> currentChunkParagraphs = [];
    int currentWordCount = 0;

    for (var paragraph in rawParagraphs) {
      final trimmedPara = paragraph.trim();
      if (trimmedPara.isEmpty) continue;

      final wordCount = _countWords(trimmedPara);

      // If a single paragraph is larger than maxWords, we split it by sentences
      if (wordCount > maxWords) {
        // First, if we have accumulated paragraphs, flush them to a chunk
        if (currentChunkParagraphs.isNotEmpty) {
          chunks.add(currentChunkParagraphs.join('\n\n'));
          currentChunkParagraphs.clear();
          currentWordCount = 0;
        }

        // Split the giant paragraph by sentences and chunk them
        final sentences = _splitIntoSentences(trimmedPara);
        final List<String> currentSentenceGroup = [];
        int sentenceGroupWordCount = 0;

        for (var sentence in sentences) {
          final sentenceWordCount = _countWords(sentence);
          if (sentenceGroupWordCount + sentenceWordCount > maxWords) {
            if (currentSentenceGroup.isNotEmpty) {
              chunks.add(currentSentenceGroup.join(' '));
              currentSentenceGroup.clear();
              sentenceGroupWordCount = 0;
            }
          }
          currentSentenceGroup.add(sentence);
          sentenceGroupWordCount += sentenceWordCount;
        }
        if (currentSentenceGroup.isNotEmpty) {
          chunks.add(currentSentenceGroup.join(' '));
        }
        continue;
      }

      // Standard grouping
      if (currentWordCount + wordCount > maxWords) {
        // Flush current group
        chunks.add(currentChunkParagraphs.join('\n\n'));
        currentChunkParagraphs.clear();
        currentWordCount = 0;
      }

      currentChunkParagraphs.add(trimmedPara);
      currentWordCount += wordCount;
    }

    // Flush any remaining text
    if (currentChunkParagraphs.isNotEmpty) {
      chunks.add(currentChunkParagraphs.join('\n\n'));
    }

    return chunks;
  }

  static int _countWords(String text) {
    if (text.trim().isEmpty) return 0;
    return text.trim().split(RegExp(r'\s+')).length;
  }

  static List<String> _splitIntoSentences(String text) {
    // Basic sentence splitting by punctuation (., !, ?) followed by space
    final sentenceRegex = RegExp(r'(?<=[.!?])\s+(?=[A-Z])|(?<=[.!?])\s*$');
    return text.split(sentenceRegex).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  }
}
