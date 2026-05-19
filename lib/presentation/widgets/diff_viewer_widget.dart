import 'package:diff_match_patch/diff_match_patch.dart';
import 'package:flutter/material.dart';
import '../../app/theme.dart';

class DiffViewerWidget extends StatelessWidget {
  final String original;
  final String rewritten;

  const DiffViewerWidget({
    super.key,
    required this.original,
    required this.rewritten,
  });

  @override
  Widget build(BuildContext context) {
    if (original.isEmpty || rewritten.isEmpty) {
      return const SizedBox.shrink();
    }

    // Compute diffs
    final dmp = DiffMatchPatch();
    final diffs = dmp.diff(original, rewritten);
    dmp.diffCleanupSemantic(diffs);

    final List<TextSpan> spans = [];

    for (var diff in diffs) {
      switch (diff.operation) {
        case DIFF_EQUAL:
          spans.add(TextSpan(
            text: diff.text,
            style: const TextStyle(color: Colors.white70),
          ));
          break;
        case DIFF_DELETE:
          spans.add(TextSpan(
            text: diff.text,
            style: TextStyle(
              color: AppTheme.errorRed.withOpacity(0.9),
              backgroundColor: AppTheme.errorRed.withOpacity(0.15),
              decoration: TextDecoration.lineThrough,
              decorationColor: AppTheme.errorRed,
            ),
          ));
          break;
        case DIFF_INSERT:
          spans.add(TextSpan(
            text: diff.text,
            style: TextStyle(
              color: AppTheme.activeEmerald,
              backgroundColor: AppTheme.activeEmerald.withOpacity(0.15),
              fontWeight: FontWeight.w600,
            ),
          ));
          break;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassBox(
        color: AppTheme.darkBg,
        borderColor: AppTheme.darkBorder,
      ),
      child: SelectableText.rich(
        TextSpan(
          children: spans,
          style: const TextStyle(
            fontSize: 15,
            height: 1.6,
          ),
        ),
      ),
    );
  }
}
