import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/plagiarism_entities.dart';
import '../../domain/usecases/winnowing_engine.dart';
import '../../data/sources/academic_integrity_crawler.dart';

// EVENTS
abstract class PlagiarismEvent {}

class ScanDocumentEvent extends PlagiarismEvent {
  final String text;
  ScanDocumentEvent(this.text);
}

class AddReferenceSourceEvent extends PlagiarismEvent {
  final String name;
  final String content;
  AddReferenceSourceEvent(this.name, this.content);
}

class ClearReferenceDatabaseEvent extends PlagiarismEvent {}

// STATES
abstract class PlagiarismState {}

class PlagiarismInitial extends PlagiarismState {
  final Map<String, String> referenceDatabase;
  PlagiarismInitial(this.referenceDatabase);
}

class PlagiarismLoading extends PlagiarismState {}

class PlagiarismSuccess extends PlagiarismState {
  final PlagiarismReport report;
  final Map<String, String> referenceDatabase;
  PlagiarismSuccess(this.report, this.referenceDatabase);
}

class PlagiarismError extends PlagiarismState {
  final String message;
  final String? errorText; // Added optional descriptive error text
  PlagiarismError(this.message, {this.errorText});
}

// BLOC
class PlagiarismBloc extends Bloc<PlagiarismEvent, PlagiarismState> {
  final WinnowingEngine _engine = WinnowingEngine();
  
  // Default reference database containing some mock academic articles to test the winnowing engine
  final Map<String, String> _referenceDatabase = {
    "Academic Ethics 101": 
        "Academic integrity is the moral code or ethical policy of academia. "
        "This includes values such as avoidance of plagiarism or cheating and maintenance of academic standards. "
        "Plagiarism is the representation of another author's language, thoughts, ideas, or expressions as one's own original work. "
        "In many countries, plagiarism is considered an academic infraction that can result in suspension or expulsion.",
    "Introduction to Quantum Computing":
        "A quantum computer is a computer that exploits quantum mechanical phenomena. "
        "At small scales, physical systems exhibit both wave-like and particle-like behaviors. "
        "Superposition and entanglement are two key principles of quantum mechanics that quantum computers leverage. "
        "Unlike classical computers that use bits, quantum computers use quantum bits or qubits.",
    "Artificial Intelligence Development":
        "Artificial intelligence is intelligence demonstrated by machines, as opposed to intelligence of humans. "
        "Modern AI systems rely on neural networks trained on vast datasets. "
        "Machine learning algorithms build a mathematical model based on sample data to make predictions or decisions.",
  };

  PlagiarismBloc() : super(PlagiarismInitial({})) {
    // Initial state setup with default references
    emit(PlagiarismInitial(Map.from(_referenceDatabase)));

    on<ScanDocumentEvent>((event, emit) async {
      emit(PlagiarismLoading());
      try {
        // 1. Crawl real-time Wikipedia, Semantic Scholar, and OpenAlex in parallel for matching articles
        final crawledRefs = await AcademicIntegrityCrawler.crawlAcademicReferences(event.text);
        
        // 2. Build the combined database merging default reference files + real crawled web references
        final combinedDatabase = Map<String, String>.from(_referenceDatabase)
          ..addAll(crawledRefs);

        // 3. Perform fingerprinting analysis using the winnowing engine
        final report = _engine.analyze(event.text, combinedDatabase);
        
        emit(PlagiarismSuccess(report, combinedDatabase));
      } catch (e) {
        emit(PlagiarismError("Scanning failed: ${e.toString()}"));
      }
    });

    on<AddReferenceSourceEvent>((event, emit) {
      if (event.name.trim().isNotEmpty && event.content.trim().isNotEmpty) {
        _referenceDatabase[event.name.trim()] = event.content.trim();
        emit(PlagiarismInitial(Map.from(_referenceDatabase)));
      }
    });

    on<ClearReferenceDatabaseEvent>((event, emit) {
      _referenceDatabase.clear();
      emit(PlagiarismInitial(Map.from(_referenceDatabase)));
    });
  }
}
