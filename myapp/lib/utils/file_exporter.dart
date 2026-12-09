import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:printing/printing.dart';
import 'package:universal_html/html.dart' as html;

/// Saves or shares generated files on every platform.
class FileExporter {
  FileExporter._();

  /// Web: browser download. Mobile/desktop: system "save as" dialog.
  /// Returns false if the user cancelled.
  static Future<bool> saveBytes(Uint8List bytes, String fileName, String mimeType) async {
    if (kIsWeb) {
      final url = html.Url.createObjectUrlFromBlob(html.Blob([bytes], mimeType));
      html.AnchorElement(href: url)
        ..download = fileName
        ..click();
      html.Url.revokeObjectUrl(url);
      return true;
    }
    final path = await FilePicker.platform.saveFile(fileName: fileName, bytes: bytes);
    return path != null;
  }

  // The BOM makes Excel open UTF-8 (₹, accented names) correctly.
  static Future<bool> saveCsv(String csv, String fileName) =>
      saveBytes(Uint8List.fromList(utf8.encode('\uFEFF$csv')), fileName, 'text/csv');

  static Future<bool> saveJson(String json, String fileName) =>
      saveBytes(Uint8List.fromList(utf8.encode(json)), fileName, 'application/json');

  /// Opens the share sheet (mobile) or downloads (web) a PDF.
  static Future<bool> sharePdf(Uint8List bytes, String fileName) =>
      Printing.sharePdf(bytes: bytes, filename: fileName);
}
