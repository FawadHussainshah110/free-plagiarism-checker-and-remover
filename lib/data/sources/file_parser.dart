import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart' as xml;

class FileParser {
  /// Parses a selected file and extracts its raw text content.
  /// Works seamlessly on Web, Android, iOS, and Desktop.
  static Future<String> parseFile(PlatformFile file) async {
    final bytes = file.bytes;
    if (bytes == null) {
      throw Exception("Unable to read file bytes. Ensure file_picker is configured correctly.");
    }

    final extension = file.extension?.toLowerCase();

    switch (extension) {
      case 'txt':
        return parseTxt(bytes);
      case 'pdf':
        return parsePdf(bytes);
      case 'docx':
        return parseDocx(bytes);
      default:
        throw Exception("Unsupported file format: .$extension. Only .txt, .pdf, and .docx are supported.");
    }
  }

  /// Parses plain text bytes
  static String parseTxt(Uint8List bytes) {
    try {
      // Handles standard UTF-8 text
      return String.fromCharCodes(bytes);
    } catch (e) {
      // Fallback
      return String.fromCharCodes(bytes);
    }
  }

  /// Extracts text from PDF bytes using syncfusion_flutter_pdf (pure Dart)
  static String parsePdf(Uint8List bytes) {
    try {
      final PdfDocument document = PdfDocument(inputBytes: bytes);
      final PdfTextExtractor extractor = PdfTextExtractor(document);
      final String text = extractor.extractText();
      document.dispose();
      return text;
    } catch (e) {
      throw Exception("Failed to parse PDF file: $e");
    }
  }

  /// Extracts text from DOCX bytes using ZipDecoder and Xml parser (pure Dart)
  static String parseDocx(Uint8List bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      final documentXmlFile = archive.findFile('word/document.xml');
      if (documentXmlFile == null) {
        throw Exception("Invalid DOCX format: word/document.xml missing.");
      }

      final contentBytes = documentXmlFile.content as List<int>;
      // Decodes XML content safely
      final contentXmlStr = String.fromCharCodes(contentBytes);
      
      final document = xml.XmlDocument.parse(contentXmlStr);
      final paragraphs = document.findAllElements('w:p');
      final List<String> extractedParagraphs = [];

      for (var p in paragraphs) {
        final textRuns = p.findAllElements('w:t');
        final text = textRuns.map((t) => t.innerText).join('');
        if (text.trim().isNotEmpty) {
          extractedParagraphs.add(text.trim());
        }
      }

      return extractedParagraphs.join('\n\n');
    } catch (e) {
      throw Exception("Failed to parse DOCX file: $e");
    }
  }
}
