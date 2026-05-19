import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../domain/entities/plagiarism_entities.dart';

class DatamuseApi {
  /// Fetches contextually appropriate single-word synonyms from the Datamuse API.
  /// No API keys required, completely free, and highly responsive.
  static Future<List<SynonymAlternative>> fetchSynonyms(String word) async {
    final cleanWord = word.trim().replaceAll(RegExp(r'[^\w]'), '');
    if (cleanWord.isEmpty) return [];

    // Query both rel_syn (direct synonyms) and ml (means-like/contextual)
    final synUrl = Uri.parse('https://api.datamuse.com/words?rel_syn=$cleanWord&max=10');
    final mlUrl = Uri.parse('https://api.datamuse.com/words?ml=$cleanWord&max=10');

    try {
      final responses = await Future.wait([
        http.get(synUrl).timeout(const Duration(seconds: 5)),
        http.get(mlUrl).timeout(const Duration(seconds: 5)),
      ]);

      final List<SynonymAlternative> results = [];
      final Set<String> seenWords = {cleanWord.toLowerCase()};

      // Helper to process response json
      void processJson(String body) {
        final List<dynamic> data = jsonDecode(body);
        for (var item in data) {
          final alternative = SynonymAlternative.fromJson(item as Map<String, dynamic>);
          final alternativeWord = alternative.word.trim().toLowerCase();
          
          // Filter to keep only single words (no phrases) and avoid duplicates
          if (alternativeWord.isNotEmpty && 
              !alternativeWord.contains(' ') && 
              !seenWords.contains(alternativeWord)) {
            results.add(alternative);
            seenWords.add(alternativeWord);
          }
        }
      }

      if (responses[0].statusCode == 200) {
        processJson(responses[0].body);
      }
      
      // If we don't have enough direct synonyms, enrich with "means-like" words
      if (results.length < 5 && responses[1].statusCode == 200) {
        processJson(responses[1].body);
      }

      // Sort by score descending (highest contextual match)
      results.sort((a, b) => b.score.compareTo(a.score));

      return results;
    } catch (e) {
      // Return empty list on network failure or timeout rather than crashing
      return [];
    }
  }
}
