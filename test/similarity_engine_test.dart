import 'package:flutter_test/flutter_test.dart';
import 'package:free_plagiarism_platform/domain/usecases/winnowing_engine.dart';
import 'package:free_plagiarism_platform/domain/entities/plagiarism_entities.dart';

void main() {
  group('WinnowingEngine Fingerprinting & Similarity Tests', () {
    late WinnowingEngine engine;
    late Map<String, String> referenceDatabase;

    setUp(() {
      engine = WinnowingEngine(k: 9, w: 5);
      referenceDatabase = {
        "Reference_A": "Academic integrity is the moral code or ethical policy of academia. "
                       "This includes values such as avoidance of plagiarism or cheating.",
        "Reference_B": "A quantum computer is a computer that exploits quantum mechanical phenomena.",
      };
    });

    test('Normalization - Removes punctuation, whitespace and converts to lowercase', () {
      final input = "Academic, INTEGRITY!!!";
      final normResult = engine.normalize(input);
      expect(normResult.normalizedText, equals("academicintegrity"));
      
      // Check that mapping index maps correctly
      // 'a' in normalized is index 0 in original
      expect(normResult.indexMap[0], equals(0));
      // 'i' (of integrity) in normalized is index 10 in original ("Academic, I...")
      expect(normResult.indexMap[8], equals(10));
    });

    test('Normalization - Strips invisible Unicode zero-width characters (academic cheats)', () {
      // String with zero width spaces injected between characters
      final input = "A\u200Bca\u200Cde\u200Dmi\uFEFFc"; // "Academic" with 4 invisible chars
      final normResult = engine.normalize(input);
      expect(normResult.normalizedText, equals("academic"));
    });

    test('Fingerprinting - Identical hashes generated for identical text runs', () {
      final doc1 = "Academic integrity is the moral code of academia.";
      final doc2 = "Academic integrity is the moral code of academia.";

      final fps1 = engine.fingerprint(doc1);
      final fps2 = engine.fingerprint(doc2);

      expect(fps1.length, equals(fps2.length));
      for (int i = 0; i < fps1.length; i++) {
        expect(fps1[i].hash, equals(fps2[i].hash));
      }
    });

    test('Similarity Scan - Flags verbatim matching plagiarism with high precision', () {
      final query = "Academic integrity is the moral code or ethical policy of academia. Some other unique text here.";
      final report = engine.analyze(query, referenceDatabase);

      // Verbatim match with Reference_A should be flagged
      expect(report.overallSimilarity, greaterThan(50.0));
      expect(report.matches.isNotEmpty, isTrue);
      expect(report.matches[0].sourceName, equals("Reference_A"));
      expect(report.bracket, equals(PlagiarismBracket.orange)); // 50-74% similarity
    });

    test('Similarity Scan - Clean document yields 0% similarity matching', () {
      final query = "This is a completely brand new and highly original sentence containing no copied segments whatsoever.";
      final report = engine.analyze(query, referenceDatabase);

      expect(report.overallSimilarity, equals(0.0));
      expect(report.matches.isEmpty, isTrue);
      expect(report.bracket, equals(PlagiarismBracket.blue));
    });
  });
}
