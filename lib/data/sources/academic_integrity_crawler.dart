import 'dart:convert';
import 'package:http/http.dart' as http;

class AcademicIntegrityCrawler {
  /// Crawls OpenAlex, Semantic Scholar, and Wikipedia in parallel for matching references
  /// based on high-value sentences extracted from the document.
  static Future<Map<String, String>> crawlAcademicReferences(String documentText) async {
    final Map<String, String> crawledDb = {};
    if (documentText.trim().isEmpty) return crawledDb;

    // 1. Extract sentences using simple punctuation splitting
    final sentenceRegex = RegExp(r'[^.!?\n]+');
    final rawSentences = sentenceRegex.allMatches(documentText)
        .map((m) => m.group(0)!.trim())
        .where((s) => s.length > 30) // Minimum character length
        .toList();

    if (rawSentences.isEmpty) return crawledDb;

    // 2. Select a representative sample of up to 12 sentences evenly distributed across the document
    final selectedSentences = <String>[];
    final maxQueries = 12;
    if (rawSentences.length <= maxQueries) {
      selectedSentences.addAll(rawSentences);
    } else {
      final double step = rawSentences.length / maxQueries;
      for (int i = 0; i < maxQueries; i++) {
        final idx = (i * step).floor();
        if (idx < rawSentences.length) {
          selectedSentences.add(rawSentences[idx]);
        }
      }
    }

    // 3. Query academic and web engines in parallel for each sentence
    final List<Future<void>> searchTasks = [];

    for (final sentence in selectedSentences) {
      searchTasks.add(_searchWikipedia(sentence, crawledDb));
      searchTasks.add(_searchSemanticScholar(sentence, crawledDb));
      searchTasks.add(_searchOpenAlex(sentence, crawledDb));
    }

    try {
      // Execute all searches in parallel, capped with a global timeout of 4 seconds
      await Future.wait(searchTasks).timeout(const Duration(milliseconds: 4000));
    } catch (_) {
      // Gracefully continue on timeout or other socket errors
    }

    return crawledDb;
  }

  /// Searches Wikipedia and loads findings into the crawled database
  static Future<void> _searchWikipedia(String sentence, Map<String, String> db) async {
    final cleanQuery = sentence.replaceAll(RegExp(r'[^\w\s]'), ' ').trim();
    if (cleanQuery.isEmpty) return;

    final url = Uri.parse(
      'https://en.wikipedia.org/w/api.php?action=query&list=search&srsearch=${Uri.encodeComponent(cleanQuery)}&utf8=&format=json&origin=*&srlimit=1'
    );

    try {
      final response = await http.get(url).timeout(const Duration(milliseconds: 1500));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final results = data['query']?['search'] as List?;
        if (results != null && results.isNotEmpty) {
          final item = results[0];
          final title = item['title'] as String;
          // Strip HTML span tags Wikipedia returns in snippets
          final snippet = (item['snippet'] as String? ?? '')
              .replaceAll(RegExp(r'<[^>]*>'), '');
          
          final pageUrl = 'https://en.wikipedia.org/wiki/${Uri.encodeComponent(title.replaceAll(" ", "_"))}';
          final key = '$title|$pageUrl';
          if (snippet.trim().isNotEmpty) {
            db[key] = snippet;
          }
        }
      }
    } catch (_) {}
  }

  /// Searches Semantic Scholar academic repository
  static Future<void> _searchSemanticScholar(String sentence, Map<String, String> db) async {
    final cleanQuery = sentence.replaceAll(RegExp(r'[^\w\s]'), ' ').trim();
    if (cleanQuery.isEmpty) return;

    final url = Uri.parse(
      'https://api.semanticscholar.org/graph/v1/paper/search?query=${Uri.encodeComponent(cleanQuery)}&limit=1&fields=title,url,abstract'
    );

    try {
      // Set polite user-agent header to ensure stability
      final response = await http.get(
        url,
        headers: {'User-Agent': 'AetheriaPlagiarismEngine/1.0 (mailto:academic-integrity@aetheria.edu)'}
      ).timeout(const Duration(milliseconds: 1500));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final papers = data['data'] as List?;
        if (papers != null && papers.isNotEmpty) {
          final paper = papers[0];
          final title = paper['title'] as String? ?? '';
          final paperUrl = paper['url'] as String? ?? '';
          final abstractText = paper['abstract'] as String? ?? '';

          if (title.isNotEmpty && abstractText.isNotEmpty) {
            final key = '$title|$paperUrl';
            db[key] = abstractText;
          }
        }
      }
    } catch (_) {}
  }

  /// Searches OpenAlex open access works index
  static Future<void> _searchOpenAlex(String sentence, Map<String, String> db) async {
    final cleanQuery = sentence.replaceAll(RegExp(r'[^\w\s]'), ' ').trim();
    if (cleanQuery.isEmpty) return;

    final url = Uri.parse(
      'https://api.openalex.org/works?search=${Uri.encodeComponent(cleanQuery)}&limit=1'
    );

    try {
      final response = await http.get(
        url,
        headers: {'User-Agent': 'AetheriaPlagiarismEngine/1.0 (mailto:academic-integrity@aetheria.edu)'}
      ).timeout(const Duration(milliseconds: 1500));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final results = data['results'] as List?;
        if (results != null && results.isNotEmpty) {
          final work = results[0];
          final title = work['title'] as String? ?? '';
          final landingUrl = work['doi'] as String? ?? work['id'] as String? ?? '';
          final year = work['publication_year'] as int? ?? 2024;
          
          if (title.isNotEmpty) {
            final key = '$title|$landingUrl';
            db[key] = '$title. Scholastic work catalogued in open registry (published $year).';
          }
        }
      }
    } catch (_) {}
  }
}
