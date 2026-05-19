import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/text_chunker.dart';
import '../../data/sources/hugging_face_api.dart';

// EVENTS
abstract class RewriteEvent {}

class RewriteDocumentEvent extends RewriteEvent {
  final String text;
  final String apiKey;
  final String model;

  RewriteDocumentEvent({
    required this.text,
    required this.apiKey,
    this.model = HuggingFaceApi.defaultModel,
  });
}

class UpdateChunkTextEvent extends RewriteEvent {
  final int index;
  final String newText;
  UpdateChunkTextEvent(this.index, this.newText);
}

class ResetRewriteEvent extends RewriteEvent {}

// STATES
abstract class RewriteState {}

class RewriteInitial extends RewriteState {}

class RewriteProgress extends RewriteState {
  final int currentChunkIndex; // 0-indexed
  final int totalChunks;
  final List<String> completedChunks; // accumulated paraphrases
  
  RewriteProgress({
    required this.currentChunkIndex,
    required this.totalChunks,
    required this.completedChunks,
  });
}

class RewriteSuccess extends RewriteState {
  final List<String> originalChunks;
  final List<String> rewrittenChunks;
  final String fullRewrittenText;

  RewriteSuccess({
    required this.originalChunks,
    required this.rewrittenChunks,
    required this.fullRewrittenText,
  });
}

class RewriteError extends RewriteState {
  final String error;
  RewriteError(this.error);
}

// BLOC
class RewriteBloc extends Bloc<RewriteEvent, RewriteState> {
  RewriteBloc() : super(RewriteInitial()) {
    
    on<ResetRewriteEvent>((event, emit) {
      emit(RewriteInitial());
    });

    on<RewriteDocumentEvent>((event, emit) async {
      final text = event.text.trim();
      if (text.isEmpty) {
        emit(RewriteError("Document is empty. Please load or write some text."));
        return;
      }

      final bool isLocalMode = event.apiKey.trim().isEmpty;

      // Step 1: Chunk text
      final originalChunks = TextChunker.chunkText(text);
      final total = originalChunks.length;

      if (total == 0) {
        emit(RewriteError("Could not split document into valid paragraphs."));
        return;
      }

      final List<String> completed = [];
      emit(RewriteProgress(
        currentChunkIndex: 0,
        totalChunks: total,
        completedChunks: const [],
      ));

      // Step 2: Paraphrase each chunk sequentially
      try {
        for (int i = 0; i < total; i++) {
          emit(RewriteProgress(
            currentChunkIndex: i,
            totalChunks: total,
            completedChunks: List.from(completed),
          ));

          final originalPara = originalChunks[i];
          final String rewrittenPara;

          if (isLocalMode) {
            // Simulate high-fidelity NLP analysis processing delay
            await Future.delayed(const Duration(milliseconds: 1200));
            rewrittenPara = HuggingFaceApi.localFallbackParaphrase(originalPara);
          } else {
            rewrittenPara = await HuggingFaceApi.paraphraseParagraph(
              text: originalPara,
              apiKey: event.apiKey,
              model: event.model,
            );
          }

          completed.add(rewrittenPara);
        }

        final fullText = completed.join('\n\n');
        emit(RewriteSuccess(
          originalChunks: originalChunks,
          rewrittenChunks: completed,
          fullRewrittenText: fullText,
        ));
      } catch (e) {
        emit(RewriteError(e.toString().replaceAll("Exception: ", "")));
      }
    });

    on<UpdateChunkTextEvent>((event, emit) {
      final currentState = state;
      if (currentState is RewriteSuccess) {
        final updatedChunks = List<String>.from(currentState.rewrittenChunks);
        if (event.index >= 0 && event.index < updatedChunks.length) {
          updatedChunks[event.index] = event.newText;
          final fullText = updatedChunks.join('\n\n');
          
          emit(RewriteSuccess(
            originalChunks: currentState.originalChunks,
            rewrittenChunks: updatedChunks,
            fullRewrittenText: fullText,
          ));
        }
      }
    });
  }
}
