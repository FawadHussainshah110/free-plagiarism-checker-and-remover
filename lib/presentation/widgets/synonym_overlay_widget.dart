import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../app/theme.dart';
import '../../data/sources/datamuse_api.dart';
import '../../domain/entities/plagiarism_entities.dart';

class InteractiveSynonymWorkspace extends StatefulWidget {
  final String text;
  final Function(String updatedText) onTextChanged;

  const InteractiveSynonymWorkspace({
    super.key,
    required this.text,
    required this.onTextChanged,
  });

  @override
  State<InteractiveSynonymWorkspace> createState() => _InteractiveSynonymWorkspaceState();
}

class _InteractiveSynonymWorkspaceState extends State<InteractiveSynonymWorkspace> {
  OverlayEntry? _overlayEntry;
  final LayerLink _layerLink = LayerLink();
  int? _activeWordIndex;

  void _dismissOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    setState(() {
      _activeWordIndex = null;
    });
  }

  void _showSynonymOverlay(BuildContext context, String word, int index, GlobalKey key) {
    _dismissOverlay();

    setState(() {
      _activeWordIndex = index;
    });

    final RenderBox renderBox = key.currentContext!.findRenderObject() as RenderBox;
    final size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (overlayContext) {
        return Stack(
          children: [
            // Tap outside to dismiss
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _dismissOverlay,
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              offset: Offset(0, size.height + 6),
              child: Material(
                color: Colors.transparent,
                child: FutureBuilder<List<SynonymAlternative>>(
                  future: DatamuseApi.fetchSynonyms(word),
                  builder: (context, snapshot) {
                    Widget content;

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      content = const Center(
                        child: SpinKitFadingCircle(
                          color: AppTheme.cyberTeal,
                          size: 24,
                        ),
                      );
                    } else if (snapshot.hasError || snapshot.data == null || snapshot.data!.isEmpty) {
                      content = const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Text(
                          "No synonyms found",
                          style: TextStyle(fontSize: 12, color: Colors.white54),
                        ),
                      );
                    } else {
                      final synonyms = snapshot.data!;
                      content = SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: synonyms.map((syn) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4.0),
                              child: ChoiceChip(
                                label: Text(
                                  syn.word,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                selected: false,
                                backgroundColor: AppTheme.darkBg,
                                selectedColor: AppTheme.cyberTeal,
                                side: const BorderSide(color: AppTheme.darkBorder),
                                onSelected: (_) {
                                  _replaceWord(index, syn.word);
                                },
                              ),
                            );
                          }).toList(),
                        ),
                      );
                    }

                    return Container(
                      width: 320,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: AppTheme.glassBox(
                        color: AppTheme.darkCard,
                        opacity: 0.95,
                        borderColor: AppTheme.cyberTeal.withOpacity(0.5),
                        borderRadius: 12,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Contextual Alternatives for '$word'",
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.cyberTeal,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              GestureDetector(
                                onTap: _dismissOverlay,
                                child: const Icon(Icons.close, size: 12, color: Colors.white54),
                              ),
                            ],
                          ),
                          const Divider(color: AppTheme.darkBorder, height: 12),
                          SizedBox(height: 38, child: content),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _replaceWord(int index, String newWord) {
    // Reconstruct the text with the word replaced
    final words = _splitTextIntoWords(widget.text);
    if (index >= 0 && index < words.length) {
      // Keep punctuation of original word if possible
      final original = words[index];
      final prefix = RegExp(r'^[^\w]+').stringMatch(original) ?? '';
      final suffix = RegExp(r'[^\w]+$').stringMatch(original) ?? '';
      
      words[index] = '$prefix$newWord$suffix';
      
      final updated = words.join(' ');
      widget.onTextChanged(updated);
    }
    _dismissOverlay();
  }

  List<String> _splitTextIntoWords(String text) {
    // Split by whitespace while preserving punctuation attached to words
    if (text.isEmpty) return [];
    return text.split(RegExp(r'\s+'));
  }

  @override
  void dispose() {
    _overlayEntry?.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = _splitTextIntoWords(widget.text);

    return CompositedTransformTarget(
      link: _layerLink,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: AppTheme.glassBox(
          color: AppTheme.darkCard,
          borderColor: AppTheme.darkBorder,
        ),
        child: Wrap(
          spacing: 6.0,
          runSpacing: 8.0,
          children: List.generate(words.length, (index) {
            final wordWithPunctuation = words[index];
            // Strip punctuation for lookup but keep it visually
            final cleanWord = wordWithPunctuation.replaceAll(RegExp(r'[^\w]'), '');
            
            if (cleanWord.isEmpty) {
              return Text(
                wordWithPunctuation,
                style: const TextStyle(fontSize: 15, color: Colors.white70),
              );
            }

            final isCurrent = _activeWordIndex == index;
            final key = GlobalKey();

            return GestureDetector(
              key: key,
              onTap: () => _showSynonymOverlay(context, cleanWord, index, key),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isCurrent 
                            ? AppTheme.cyberTeal 
                            : AppTheme.cyberTeal.withOpacity(0.15),
                        width: isCurrent ? 2.0 : 1.0,
                      ),
                    ),
                    color: isCurrent 
                        ? AppTheme.cyberTeal.withOpacity(0.1) 
                        : Colors.transparent,
                  ),
                  child: Text(
                    wordWithPunctuation,
                    style: TextStyle(
                      fontSize: 15,
                      color: isCurrent ? AppTheme.cyberTeal : Colors.white.withOpacity(0.9),
                      fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
