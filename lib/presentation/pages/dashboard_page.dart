import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/theme.dart';
import '../../data/sources/file_parser.dart';
import '../../domain/entities/plagiarism_entities.dart';
import '../bloc/plagiarism_bloc.dart';
import '../bloc/rewrite_bloc.dart';
import '../widgets/diff_viewer_widget.dart';
import '../widgets/gauge_chart.dart';
import '../widgets/synonym_overlay_widget.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _tokenController = TextEditingController();
  final TextEditingController _customRefNameController =
      TextEditingController();
  final TextEditingController _customRefContentController =
      TextEditingController();

  late TabController _tabController;
  String _selectedModel = 'meta-llama/Meta-Llama-3-8B-Instruct';
  bool _isSettingsOpen = false;
  String _uploadStatus = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Pre-populate with sample text so the user can test the Winnowing algorithm immediately!
    _inputController.text =
        "Plagiarism is the representation of another author's language, thoughts, ideas, or expressions as one's own original work. "
        "Academic integrity is the moral code of academia. Superposition and entanglement are key quantum mechanics principles.";
  }

  @override
  void dispose() {
    _inputController.dispose();
    _tokenController.dispose();
    _customRefNameController.dispose();
    _customRefContentController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickAndParseFile() async {
    setState(() {
      _uploadStatus = 'Reading file...';
    });
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'pdf', 'docx'],
        withData: true, // Crucial for Web & Mobile binary access
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final extractedText = await FileParser.parseFile(file);
        setState(() {
          _inputController.text = extractedText;
          _uploadStatus = "Loaded '${file.name}' successfully!";
        });
      } else {
        setState(() {
          _uploadStatus = '';
        });
      }
    } catch (e) {
      setState(() {
        _uploadStatus = "Error: ${e.toString().replaceAll("Exception: ", "")}";
      });
    }
  }

  void _scanForPlagiarism() {
    context.read<PlagiarismBloc>().add(
      ScanDocumentEvent(_inputController.text),
    );
    _tabController.animateTo(0);
  }

  void _paraphraseDocument() {
    context.read<RewriteBloc>().add(
      RewriteDocumentEvent(
        text: _inputController.text,
        apiKey: _tokenController.text,
        model: _selectedModel,
      ),
    );
    _tabController.animateTo(1);
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      body: Stack(
        children: [
          // Background subtle grid decoration
          Positioned.fill(
            child: Opacity(
              opacity: 0.03,
              child: Image.network(
                'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?q=80&w=1964&auto=format&fit=crop',
                fit: BoxFit.cover,
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  _buildHeader(),
                  const SizedBox(height: 20),
                  Expanded(
                    child: isDesktop
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: _buildLeftInputWorkspace(),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                flex: 6,
                                child: _buildRightOutputWorkspace(),
                              ),
                            ],
                          )
                        : SingleChildScrollView(
                            child: Column(
                              children: [
                                _buildLeftInputWorkspace(),
                                const SizedBox(height: 24),
                                SizedBox(
                                  height: 600,
                                  child: _buildRightOutputWorkspace(),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),

          // Settings Overlay
          if (_isSettingsOpen) _buildSettingsOverlay(),
        ],
      ),
    );
  }

  // HEADER
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppTheme.cyberTeal, AppTheme.neonPurple],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.cyberTeal.withOpacity(0.3),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: const Icon(
                Icons.shield_outlined,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "AETHERIA",
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    letterSpacing: 2.0,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                Text(
                  "INTEGRITY & PLAGIARISM WORKSPACE",
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    letterSpacing: 1.0,
                    color: AppTheme.cyberTeal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
        Row(
          children: [
            TextButton.icon(
              icon: const Icon(Icons.settings, color: AppTheme.cyberTeal),
              label: const Text(
                "Settings & DB",
                style: TextStyle(color: Colors.white70),
              ),
              onPressed: () {
                setState(() {
                  _isSettingsOpen = true;
                });
              },
            ),
          ],
        ),
      ],
    );
  }

  // LEFT COLUMN: INPUT WORKSPACE
  Widget _buildLeftInputWorkspace() {
    return Container(
      decoration: AppTheme.glassBox(color: AppTheme.darkCard, opacity: 0.75),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Document Input",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              ElevatedButton.icon(
                onPressed: _pickAndParseFile,
                icon: const Icon(
                  Icons.cloud_upload_outlined,
                  size: 16,
                  color: Colors.white,
                ),
                label: const Text(
                  "Upload (TXT/PDF/DOCX)",
                  style: TextStyle(fontSize: 12, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.darkBorder,
                  elevation: 0,
                  side: const BorderSide(color: AppTheme.darkBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          ),
          if (_uploadStatus.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Text(
                _uploadStatus,
                style: TextStyle(
                  fontSize: 12,
                  color: _uploadStatus.contains("Error")
                      ? AppTheme.errorRed
                      : AppTheme.cyberTeal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(height: 14),
          Expanded(
            child: TextField(
              controller: _inputController,
              maxLines: null,
              minLines: 15,
              style: const TextStyle(
                fontSize: 14,
                height: 1.6,
                color: Colors.white,
              ),
              decoration: const InputDecoration(
                hintText: "Type or paste your academic document here...",
                alignLabelWithHint: true,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _scanForPlagiarism,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.cyberTeal.withOpacity(0.1),
                    side: const BorderSide(
                      color: AppTheme.cyberTeal,
                      width: 1.5,
                    ),
                    shadowColor: AppTheme.cyberTeal.withOpacity(0.3),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "SCAN SIMILARITY",
                    style: TextStyle(
                      color: AppTheme.cyberTeal,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(
                      colors: [AppTheme.cyberTeal, AppTheme.neonPurple],
                    ),
                  ),
                  child: ElevatedButton(
                    onPressed: _paraphraseDocument,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      "REMOVE PLAGIARISM",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // RIGHT COLUMN: OUTPUT WORKSPACE
  Widget _buildRightOutputWorkspace() {
    return Container(
      decoration: AppTheme.glassBox(color: AppTheme.darkCard, opacity: 0.75),
      child: Column(
        children: [
          TabBar(
            controller: _tabController,
            indicatorColor: AppTheme.cyberTeal,
            labelColor: AppTheme.cyberTeal,
            unselectedLabelColor: Colors.white60,
            tabs: const [
              Tab(
                icon: Icon(Icons.analytics_outlined),
                text: "Similarity Report",
              ),
              Tab(
                icon: Icon(Icons.auto_awesome_outlined),
                text: "AI Paraphraser",
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildSimilarityReportTab(), _buildParaphraserTab()],
            ),
          ),
        ],
      ),
    );
  }

  // TAB 1: SIMILARITY REPORT
  Widget _buildSimilarityReportTab() {
    return BlocBuilder<PlagiarismBloc, PlagiarismState>(
      builder: (context, state) {
        if (state is PlagiarismLoading) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SpinKitFadingCircle(color: AppTheme.cyberTeal, size: 50),
                SizedBox(height: 16),
                Text("Analyzing document fingerprinting arrays..."),
              ],
            ),
          );
        }

        if (state is PlagiarismSuccess) {
          final report = state.report;
          final hasMatches = report.matches.isNotEmpty;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    GaugeChart(percentage: report.overallSimilarity),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStatCard(
                          "Document Matches",
                          "${report.matches.length}",
                        ),
                        const SizedBox(height: 10),
                        _buildStatCard(
                          "Safety Status",
                          report.overallSimilarity > 25.0
                              ? "CRITICAL MATCH"
                              : "SAFE",
                          color: report.overallSimilarity > 25.0
                              ? AppTheme.errorRed
                              : AppTheme.activeEmerald,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "High-Fidelity Match Details",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const Divider(color: AppTheme.darkBorder, height: 20),
                if (!hasMatches)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40.0),
                    child: Text(
                      "No matches detected! Document possesses perfect unique fingerprint signature.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.activeEmerald,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: report.matches.length,
                    itemBuilder: (context, index) {
                      final match = report.matches[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: AppTheme.glassBox(
                          color: AppTheme.darkBg,
                          borderColor: AppTheme.errorRed.withOpacity(0.3),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          match.sourceName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.errorRed,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                      if (match.sourceUrl != null && match.sourceUrl!.isNotEmpty) ...[
                                        const SizedBox(width: 8),
                                        Tooltip(
                                          message: "Launch academic / web citation index",
                                          child: InkWell(
                                            onTap: () async {
                                              final uri = Uri.parse(match.sourceUrl!);
                                              if (await canLaunchUrl(uri)) {
                                                await launchUrl(uri, mode: LaunchMode.externalApplication);
                                              }
                                            },
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: AppTheme.cyberTeal.withOpacity(0.1),
                                                border: Border.all(color: AppTheme.cyberTeal.withOpacity(0.4)),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.open_in_new, size: 10, color: AppTheme.cyberTeal),
                                                  SizedBox(width: 4),
                                                  Text(
                                                    "VIEW SOURCE",
                                                    style: TextStyle(
                                                      color: AppTheme.cyberTeal,
                                                      fontSize: 9,
                                                      fontWeight: FontWeight.bold,
                                                      letterSpacing: 0.5,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.errorRed.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    "100% Match",
                                    style: TextStyle(
                                      color: AppTheme.errorRed,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            RichText(
                              text: TextSpan(
                                children: [
                                  const TextSpan(
                                    text: "Matching: ",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white54,
                                      fontSize: 13,
                                    ),
                                  ),
                                  TextSpan(
                                    text: match.matchingText,
                                    style: TextStyle(
                                      color: Colors.white,
                                      backgroundColor: AppTheme.errorRed
                                          .withOpacity(0.15),
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        }

        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shield_outlined, size: 60, color: AppTheme.darkBorder),
              SizedBox(height: 16),
              Text(
                "Click 'Scan Similarity' to verify academic document fingerprinting.",
                style: TextStyle(color: Colors.white38),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
    String label,
    String val, {
    Color color = Colors.white,
  }) {
    return Container(
      width: 180,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: AppTheme.glassBox(
        color: AppTheme.darkBg,
        borderColor: AppTheme.darkBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.white38,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            val,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // TAB 2: AI PARAPHRASER
  Widget _buildParaphraserTab() {
    return BlocBuilder<RewriteBloc, RewriteState>(
      builder: (context, state) {
        if (state is RewriteProgress) {
          final progressPercent = (state.currentChunkIndex / state.totalChunks);
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SpinKitFadingCircle(color: AppTheme.cyberTeal, size: 50),
                const SizedBox(height: 20),
                Text(
                  "Paraphrasing: Chunk ${state.currentChunkIndex + 1} of ${state.totalChunks}...",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: 250,
                  child: LinearProgressIndicator(
                    value: progressPercent,
                    color: AppTheme.cyberTeal,
                    backgroundColor: AppTheme.darkBorder,
                  ),
                ),
              ],
            ),
          );
        }

        if (state is RewriteSuccess) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Plagiarism-Free Document",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: state.fullRewrittenText),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Rewritten document copied to clipboard!",
                            ),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.copy_all,
                        size: 16,
                        color: Colors.white,
                      ),
                      label: const Text(
                        "Copy Text",
                        style: TextStyle(color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.cyberTeal.withOpacity(0.2),
                        side: const BorderSide(color: AppTheme.cyberTeal),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Interactive Synonym mapping workspace
                InteractiveSynonymWorkspace(
                  text: state.fullRewrittenText,
                  onTextChanged: (newText) {
                    // Update state in BLoC
                    context.read<RewriteBloc>().add(
                      UpdateChunkTextEvent(0, newText),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Final Paraphrased Output",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: state.fullRewrittenText),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Paraphrased output copied!",
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.content_copy, size: 14, color: AppTheme.cyberTeal),
                      label: const Text(
                        "Copy Plain Text",
                        style: TextStyle(color: AppTheme.cyberTeal, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const Divider(color: AppTheme.darkBorder, height: 10),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.glassBox(
                    color: AppTheme.darkCard,
                    borderColor: AppTheme.darkBorder,
                    borderRadius: 12,
                  ),
                  child: SelectableText(
                    state.fullRewrittenText,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white,
                      height: 1.6,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  "Syntax Transformation & Diffs",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const Divider(color: AppTheme.darkBorder, height: 20),

                // Side-by-side or block diff comparison
                DiffViewerWidget(
                  original: state.originalChunks.join('\n\n'),
                  rewritten: state.fullRewrittenText,
                ),
              ],
            ),
          );
        }

        if (state is RewriteError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppTheme.errorRed,
                    size: 50,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    state.error,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      context.read<RewriteBloc>().add(ResetRewriteEvent());
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.darkBorder,
                    ),
                    child: const Text("Reset Workspace"),
                  ),
                ],
              ),
            ),
          );
        }

        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome_outlined,
                size: 60,
                color: AppTheme.darkBorder,
              ),
              const SizedBox(height: 16),
              const Text(
                "Click 'Remove Plagiarism' to run advanced active-passive style shifts.",
                style: TextStyle(color: Colors.white38),
              ),
              const SizedBox(height: 14),
              Text(
                _tokenController.text.isEmpty
                    ? "💡 Ready in Smart Local Fallback Mode (Set Hugging Face token in Settings to unlock deep scholastic AI models)"
                    : "Ready with Hugging Face Serverless client.",
                style: TextStyle(
                  fontSize: 12,
                  color: _tokenController.text.isEmpty
                      ? AppTheme.cyberTeal
                      : AppTheme.cyberTeal,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // SETTINGS MODAL OVERLAY
  Widget _buildSettingsOverlay() {
    return Positioned.fill(
      child: Stack(
        children: [
          // Blur / dark background
          GestureDetector(
            onTap: () {
              setState(() {
                _isSettingsOpen = false;
              });
            },
            child: Container(color: Colors.black.withOpacity(0.6)),
          ),
          Center(
            child: Container(
              width: 500,
              constraints: const BoxConstraints(
                maxHeight: 650,
              ),
              padding: const EdgeInsets.all(24),
              decoration: AppTheme.glassBox(
                color: AppTheme.darkCard,
                opacity: 0.95,
                borderColor: AppTheme.cyberTeal.withOpacity(0.5),
                borderRadius: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Workspace Settings",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white54),
                          onPressed: () {
                            setState(() {
                              _isSettingsOpen = false;
                            });
                          },
                        ),
                      ],
                    ),
                    const Divider(color: AppTheme.darkBorder, height: 20),
                    const Text(
                      "HUGGING FACE SERVERLESS INFERENCE API",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.cyberTeal,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _tokenController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        hintText: "Enter your free HF token (hf_...)",
                        labelText: "Inference API Token",
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Get a free token by registering on huggingface.co. Ensures 100% zero operational infrastructure cost.",
                      style: TextStyle(fontSize: 11, color: Colors.white38),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      "SELECT AI TRANSFORMATION MODEL",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.cyberTeal,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedModel,
                      dropdownColor: AppTheme.darkBg,
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(horizontal: 16),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'meta-llama/Meta-Llama-3-8B-Instruct',
                          child: Text("Llama 3 8B Instruct"),
                        ),
                        DropdownMenuItem(
                          value: 'mistralai/Mistral-7B-Instruct-v0.3',
                          child: Text(
                            "Mistral 7B Instruct v0.3 (Highly Responsive)",
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedModel = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      "REFERENCE SIMILARITY DATABASE",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.cyberTeal,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _customRefNameController,
                      decoration: const InputDecoration(
                        hintText: "E.g., Wikipedia Essay Extract",
                        labelText: "Document Name",
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _customRefContentController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText:
                            "Paste source text to check matches against...",
                        labelText: "Source Content",
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            context.read<PlagiarismBloc>().add(
                              AddReferenceSourceEvent(
                                _customRefNameController.text,
                                _customRefContentController.text,
                              ),
                            );
                            setState(() {
                              _customRefNameController.clear();
                              _customRefContentController.clear();
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "Reference source added to fingerprint registry!",
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.add,
                            size: 16,
                            color: Colors.white,
                          ),
                          label: const Text(
                            "Register Reference",
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.darkBorder,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
