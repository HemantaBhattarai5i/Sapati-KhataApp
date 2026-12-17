import 'dart:typed_data';
import 'dart:ui';

import 'package:file_saver/file_saver.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_language.dart';
import 'export_model.dart';
import 'ods_writer.dart';
import 'xlsx_writer.dart';

enum ExportFormat { xlsx, ods }

extension ExportFormatX on ExportFormat {
  String get extension => switch (this) {
    ExportFormat.xlsx => 'xlsx',
    ExportFormat.ods => 'ods',
  };

  String get label => switch (this) {
    ExportFormat.xlsx => 'Excel (.xlsx)',
    ExportFormat.ods => 'LibreOffice / ODF (.ods)',
  };

  String get mimeType => switch (this) {
    ExportFormat.xlsx =>
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    ExportFormat.ods => 'application/vnd.oasis.opendocument.spreadsheet',
  };

  MimeType get saverMimeType => switch (this) {
    ExportFormat.xlsx => MimeType.microsoftExcel,
    ExportFormat.ods => MimeType.openDocSheets,
  };
}

class ExportOutcome {
  const ExportOutcome({
    required this.fileName,
    required this.savedPath,
    required this.bytes,
    required this.format,
  });

  final String fileName;
  final String savedPath;
  final Uint8List bytes;
  final ExportFormat format;
}

Uint8List buildExportBytes(ExportBook book, ExportFormat format) {
  return switch (format) {
    ExportFormat.xlsx => buildXlsx(book),
    ExportFormat.ods => buildOds(book),
  };
}

Future<ExportOutcome> saveExport(
  ExportBook book,
  ExportFormat format,
) async {
  final bytes = buildExportBytes(book, format);
  final fileName = '${book.fileBaseName}.${format.extension}';
  final savedPath = await FileSaver.instance.saveFile(
    name: book.fileBaseName,
    bytes: bytes,
    fileExtension: format.extension,
    mimeType: format.saverMimeType,
  );
  return ExportOutcome(
    fileName: fileName,
    savedPath: savedPath,
    bytes: bytes,
    format: format,
  );
}

Future<ShareResult> shareExport(
  ExportOutcome outcome, {
  Rect? sharePositionOrigin,
}) {
  final file = XFile.fromData(
    outcome.bytes,
    name: outcome.fileName,
    mimeType: outcome.format.mimeType,
  );
  return SharePlus.instance.share(
    ShareParams(
      files: [file],
      fileNameOverrides: [outcome.fileName],
      subject: outcome.fileName,
      text: AppStrings.tr(
        'सापटी खाता — ${outcome.fileName}',
        'Sapati Khata — ${outcome.fileName}',
        'सापटी खाता — ${outcome.fileName}',
      ),
      title: AppStrings.tr('सापटी खाता', 'Sapati Khata', 'सापटी खाता'),
      sharePositionOrigin: sharePositionOrigin,
    ),
  );
}
