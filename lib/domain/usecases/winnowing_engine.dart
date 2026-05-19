import 'dart:math';
import '../entities/plagiarism_entities.dart';

class NormalizedResult {
  final String normalizedText;
  final List<int> indexMap; // normalized index -> original index

  NormalizedResult(this.normalizedText, this.indexMap);
}

class WinnowingEngine {
  final int k; // N-gram size (characters)
  final int w; // Window size for winnowing

  WinnowingEngine({
    this.k = 9,
    this.w = 5,
  });

  /// Normalizes the input text by:
  /// 1. Removing zero-width spaces and other invisible/lookalike Unicode characters.
  /// 2. Lowercasing everything.
  /// 3. Retaining only alphanumeric characters (a-z, 0-9).
  /// 4. Maintaining a map from the normalized index back to the original index.
  NormalizedResult normalize(String text) {
    // 1. Pre-remove zero-width and invisible characters
    // \u200B (zero-width space), \u200C (zero-width non-joiner), \u200D (zero-width joiner), \uFEFF (zero-width no-break space)
    final invisibleRegex = RegExp(r'[\u200B-\u200D\uFEFF\u200E\u200F\u202A-\u202E]');
    final cleanText = text.replaceAll(invisibleRegex, '');

    final indexMap = <int>[];
    final buffer = StringBuffer();

    // To handle original indexing precisely, we track characters in the original text
    // matching what was replaced. Let's do a character-by-character scan of the original text.
    for (int i = 0; i < text.length; i++) {
      final char = text[i];
      // Skip zero-width characters in index mapping
      if (invisibleRegex.hasMatch(char)) {
        continue;
      }

      final charLower = char.toLowerCase();
      // Keep only alphanumeric characters (a-z, 0-9)
      final code = charLower.codeUnitAt(0);
      final isAlphanumeric = (code >= 97 && code <= 122) || (code >= 48 && code <= 57);

      if (isAlphanumeric) {
        buffer.write(charLower);
        indexMap.add(i);
      }
    }

    return NormalizedResult(buffer.toString(), indexMap);
  }

  /// Generates hashes for N-grams of normalized text using a Rabin-Karp polynomial rolling hash.
  List<DocumentFingerprint> generateFingerprints(NormalizedResult norm) {
    final text = norm.normalizedText;
    final indexMap = norm.indexMap;
    final fingerprints = <DocumentFingerprint>[];

    if (text.length < k) {
      return fingerprints;
    }

    // Rabin-Karp rolling hash parameters
    // p is prime base, m is prime modulo
    const int p = 31;
    const int m = 1000000007;

    // Precalculate p^(k-1) % m
    int pK1 = 1;
    for (int i = 0; i < k - 1; i++) {
      pK1 = (pK1 * p) % m;
    }

    // Compute first hash
    int currentHash = 0;
    for (int i = 0; i < k; i++) {
      final charCode = text.codeUnitAt(i);
      currentHash = (currentHash * p + charCode) % m;
    }

    // Add first N-gram
    final firstOrigPos = indexMap[0];
    final firstOrigLen = indexMap[k - 1] - firstOrigPos + 1;
    fingerprints.add(DocumentFingerprint(
      hash: currentHash,
      position: firstOrigPos,
      length: firstOrigLen,
    ));

    // Compute remaining rolling hashes
    for (int i = 1; i <= text.length - k; i++) {
      final prevCharCode = text.codeUnitAt(i - 1);
      final nextCharCode = text.codeUnitAt(i + k - 1);

      // Roll hash: H(s') = ((H(s) - c_0 * p^(k-1)) * p + c_k) % m
      int val = (currentHash - (prevCharCode * pK1) % m) % m;
      if (val < 0) val += m;
      currentHash = (val * p + nextCharCode) % m;

      final origPos = indexMap[i];
      final origLen = indexMap[i + k - 1] - origPos + 1;

      fingerprints.add(DocumentFingerprint(
        hash: currentHash,
        position: origPos,
        length: origLen,
      ));
    }

    return fingerprints;
  }

  /// Winnowing algorithm: Selects the minimum hash in each sliding window of size w.
  /// If there's a tie, selects the rightmost minimum.
  List<DocumentFingerprint> winnow(List<DocumentFingerprint> allFingerprints) {
    final selected = <DocumentFingerprint>[];
    if (allFingerprints.isEmpty) return selected;

    final n = allFingerprints.length;
    if (n < w) {
      // If we have fewer N-grams than window size, select the absolute minimum
      int minIdx = 0;
      for (int i = 1; i < n; i++) {
        if (allFingerprints[i].hash <= allFingerprints[minIdx].hash) {
          minIdx = i;
        }
      }
      return [allFingerprints[minIdx]];
    }

    // Keep track of the selected fingerprints by positions/hash to avoid duplicates
    final seenPositions = <int>{};

    // Sliding window of size w
    for (int i = 0; i <= n - w; i++) {
      int minIdx = i;
      for (int j = 1; j < w; j++) {
        final currentIdx = i + j;
        // Strict '<=' picks the rightmost minimum in case of ties
        if (allFingerprints[currentIdx].hash <= allFingerprints[minIdx].hash) {
          minIdx = currentIdx;
        }
      }

      final chosen = allFingerprints[minIdx];
      if (!seenPositions.contains(chosen.position)) {
        selected.add(chosen);
        seenPositions.add(chosen.position);
      }
    }

    return selected;
  }

  /// Calculates the document fingerprint set.
  List<DocumentFingerprint> fingerprint(String text) {
    final norm = normalize(text);
    final allFps = generateFingerprints(norm);
    return winnow(allFps);
  }

  /// Compares an input document against multiple reference documents.
  /// Returns a full PlagiarismReport detailing matches and overall similarity.
  PlagiarismReport analyze(String originalText, Map<String, String> referenceDatabase) {
    if (originalText.trim().isEmpty) {
      return PlagiarismReport(
        originalText: originalText,
        overallSimilarity: 0.0,
        matches: [],
        bracket: PlagiarismBracket.blue,
      );
    }

    final origNorm = normalize(originalText);
    final origAllFps = generateFingerprints(origNorm);
    final origFingerprints = winnow(origAllFps);

    if (origFingerprints.isEmpty) {
      return PlagiarismReport(
        originalText: originalText,
        overallSimilarity: 0.0,
        matches: [],
        bracket: PlagiarismBracket.blue,
      );
    }

    // Fingerprint set of the original document
    final origHashes = {for (var fp in origFingerprints) fp.hash: fp};
    final matchedHashes = <int, DocumentFingerprint>{};
    final matchesList = <PlagiarismMatch>[];

    // For tracking which character indices in the original are matching
    final matchedIndices = List<bool>.filled(originalText.length, false);

    // Look for matches across reference database
    referenceDatabase.forEach((refName, refContent) {
      final parts = refName.split('|');
      final cleanRefName = parts[0];
      final refUrl = parts.length > 1 ? parts[1] : null;

      final refNorm = normalize(refContent);
      final refAllFps = generateFingerprints(refNorm);
      final refFingerprints = winnow(refAllFps);

      // Build a fast lookup map for reference fingerprints
      final refHashes = {for (var fp in refFingerprints) fp.hash: fp};

      // Find common hashes
      for (var origFp in origFingerprints) {
        if (refHashes.containsKey(origFp.hash)) {
          matchedHashes[origFp.hash] = origFp;
          final refFp = refHashes[origFp.hash]!;

          // Capture verbatim match string from both documents
          final originalMatchText = originalText.substring(
            origFp.position,
            min(origFp.position + origFp.length, originalText.length),
          );

          final referenceMatchText = refContent.substring(
            refFp.position,
            min(refFp.position + refFp.length, refContent.length),
          );

          matchesList.add(PlagiarismMatch(
            sourceName: cleanRefName,
            sourceText: referenceMatchText,
            matchingText: originalMatchText,
            startIndex: origFp.position,
            endIndex: min(origFp.position + origFp.length, originalText.length),
            similarityScore: 1.0, // Exact rolling hash match
            sourceUrl: refUrl,
          ));

          // Mark character range as matched in the original document
          final endPos = min(origFp.position + origFp.length, originalText.length);
          for (int c = origFp.position; c < endPos; c++) {
            matchedIndices[c] = true;
          }
        }
      }
    });

    // Merge adjacent/overlapping matches from the same source to keep the UI clean
    final mergedMatches = _mergeMatches(matchesList, originalText);

    // Calculate density-based similarity score: percentage of matching characters in the document
    int matchedCharCount = 0;
    for (int i = 0; i < originalText.length; i++) {
      // Exclude pure whitespace from similarity density to avoid inflating empty space matches
      if (matchedIndices[i] && originalText[i].trim().isNotEmpty) {
        matchedCharCount++;
      }
    }

    int totalCharCount = 0;
    for (int i = 0; i < originalText.length; i++) {
      if (originalText[i].trim().isNotEmpty) {
        totalCharCount++;
      }
    }

    final double overallSimilarity = totalCharCount > 0
        ? (matchedCharCount / totalCharCount) * 100.0
        : 0.0;

    final bracket = PlagiarismReport.getBracketForScore(overallSimilarity);

    return PlagiarismReport(
      originalText: originalText,
      overallSimilarity: double.parse(overallSimilarity.toStringAsFixed(1)),
      matches: mergedMatches,
      bracket: bracket,
    );
  }

  /// Merges overlapping or closely adjacent matches from the same source to keep the report clean.
  List<PlagiarismMatch> _mergeMatches(List<PlagiarismMatch> matches, String originalText) {
    if (matches.isEmpty) return [];

    // Group matches by source
    final grouped = <String, List<PlagiarismMatch>>{};
    for (var m in matches) {
      grouped.putIfAbsent(m.sourceName, () => []).add(m);
    }

    final merged = <PlagiarismMatch>[];

    grouped.forEach((sourceName, sourceMatches) {
      // Sort matches by start index
      sourceMatches.sort((a, b) => a.startIndex.compareTo(b.startIndex));

      var current = sourceMatches[0];

      for (int i = 1; i < sourceMatches.length; i++) {
        final next = sourceMatches[i];

        // If next match starts before current match ends + threshold (e.g. 15 characters to bridge small gaps)
        if (next.startIndex <= current.endIndex + 15) {
          final newEndIndex = max(current.endIndex, next.endIndex);
          final newMatchingText = originalText.substring(current.startIndex, newEndIndex);

          current = PlagiarismMatch(
            sourceName: sourceName,
            sourceText: current.sourceText + (next.startIndex > current.endIndex ? ' ... ' : '') + next.sourceText,
            matchingText: newMatchingText,
            startIndex: current.startIndex,
            endIndex: newEndIndex,
            similarityScore: 1.0,
            sourceUrl: current.sourceUrl,
          );
        } else {
          merged.add(current);
          current = next;
        }
      }
      merged.add(current);
    });

    // Sort final merged list by appearance in document
    merged.sort((a, b) => a.startIndex.compareTo(b.startIndex));
    return merged;
  }
}
