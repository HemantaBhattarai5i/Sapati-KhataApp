import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'export_model.dart';

/// Writes a small, standards-compliant XLSX workbook without pulling in a
/// spreadsheet package. All strings are inline strings, so the file has no
/// shared-string table to get out of sync.
Uint8List buildXlsx(ExportBook book) {
  final archive = Archive();
  final sheetCount = book.sheets.length;

  void add(String name, String content) {
    archive.add(ArchiveFile.string(name, content));
  }

  add('[Content_Types].xml', _contentTypes(sheetCount));
  add('_rels/.rels', _rootRels());
  add('docProps/core.xml', _coreProps(book));
  add('docProps/app.xml', _appProps());
  add('xl/workbook.xml', _workbook(book));
  add('xl/_rels/workbook.xml.rels', _workbookRels(sheetCount));
  add('xl/styles.xml', _styles());
  for (var i = 0; i < book.sheets.length; i++) {
    add('xl/worksheets/sheet${i + 1}.xml', _sheet(book.sheets[i]));
  }

  final bytes = ZipEncoder().encode(archive);
  return Uint8List.fromList(bytes);
}

String _contentTypes(int sheetCount) {
  final buffer = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">',
    )
    ..write(
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>',
    )
    ..write('<Default Extension="xml" ContentType="application/xml"/>')
    ..write(
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>',
    )
    ..write(
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>',
    )
    ..write(
      '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>',
    )
    ..write(
      '<Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>',
    );
  for (var i = 0; i < sheetCount; i++) {
    buffer.write(
      '<Override PartName="/xl/worksheets/sheet${i + 1}.xml" '
      'ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
    );
  }
  buffer.write('</Types>');
  return buffer.toString();
}

String _rootRels() {
  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
      '<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>'
      '</Relationships>';
}

String _coreProps(ExportBook book) {
  final stamp = book.createdAt.toUtc().toIso8601String();
  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
      'xmlns:dc="http://purl.org/dc/elements/1.1/" '
      'xmlns:dcterms="http://purl.org/dc/terms/" '
      'xmlns:dcmitype="http://purl.org/dc/dcmitype/" '
      'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">'
      '<dc:title>${_escape(book.title)}</dc:title>'
      '<dc:creator>Sapati Khata</dc:creator>'
      '<cp:lastModifiedBy>Sapati Khata</cp:lastModifiedBy>'
      '<dcterms:created xsi:type="dcterms:W3CDTF">$stamp</dcterms:created>'
      '<dcterms:modified xsi:type="dcterms:W3CDTF">$stamp</dcterms:modified>'
      '</cp:coreProperties>';
}

String _appProps() {
  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties" '
      'xmlns:vt="http://schemas.openxmlformats.org/officeDocument/2006/docPropsVTypes">'
      '<Application>Sapati Khata</Application>'
      '<AppVersion>1.0</AppVersion>'
      '</Properties>';
}

String _workbook(ExportBook book) {
  final buffer = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">',
    )
    ..write(
      '<bookViews><workbookView xWindow="0" yWindow="0" windowWidth="24000" windowHeight="14000"/></bookViews>',
    )
    ..write('<sheets>');
  for (var i = 0; i < book.sheets.length; i++) {
    buffer.write(
      '<sheet name="${_escape(book.sheets[i].name)}" sheetId="${i + 1}" r:id="rId${i + 1}"/>',
    );
  }
  buffer
    ..write('</sheets>')
    ..write('<calcPr calcId="191029"/>')
    ..write('</workbook>');
  return buffer.toString();
}

String _workbookRels(int sheetCount) {
  final buffer = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
    );
  for (var i = 0; i < sheetCount; i++) {
    buffer.write(
      '<Relationship Id="rId${i + 1}" '
      'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" '
      'Target="worksheets/sheet${i + 1}.xml"/>',
    );
  }
  buffer
    ..write(
      '<Relationship Id="rId${sheetCount + 1}" '
      'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" '
      'Target="styles.xml"/>',
    )
    ..write('</Relationships>');
  return buffer.toString();
}

String _sheet(ExportSheet sheet) {
  final columnCount = sheet.columnCount;
  final lastColumn = _columnLetter(columnCount);
  final rowCount = sheet.rowCount;
  final buffer = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">',
    )
    ..write('<sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>')
    ..write('<dimension ref="A1:$lastColumn${rowCount < 1 ? 1 : rowCount}"/>')
    ..write(
      '<sheetViews><sheetView workbookViewId="0" showGridLines="0">',
    );
  if (sheet.freezeRows > 0) {
    buffer.write(
      '<pane ySplit="${sheet.freezeRows}" topLeftCell="A${sheet.freezeRows + 1}" '
      'activePane="bottomLeft" state="frozen"/>',
    );
  }
  buffer
    ..write('</sheetView></sheetViews>')
    ..write('<sheetFormatPr defaultRowHeight="20"/>');

  buffer.write('<cols>');
  for (var i = 1; i <= columnCount; i++) {
    final width = i <= sheet.widths.length ? sheet.widths[i - 1] : 14;
    buffer.write(
      '<col min="$i" max="$i" width="${width.toStringAsFixed(2)}" customWidth="1"/>',
    );
  }
  buffer.write('</cols>');

  buffer.write('<sheetData>');
  for (var rowIndex = 0; rowIndex < sheet.rows.length; rowIndex++) {
    final row = sheet.rows[rowIndex];
    final rowNumber = rowIndex + 1;
    final height = sheet.rowHeights[rowIndex] ?? _defaultRowHeight(sheet, rowIndex);
    buffer.write(
      '<row r="$rowNumber" ht="${height.toStringAsFixed(2)}" customHeight="1">',
    );
    for (var columnIndex = 0; columnIndex < row.length; columnIndex++) {
      final cell = row[columnIndex];
      if (cell.isEmpty) continue;
      final ref = '${_columnLetter(columnIndex + 1)}$rowNumber';
      final style = _styleIndex(cell.style);
      if (cell.isNumber) {
        buffer.write(
          '<c r="$ref" s="$style"><v>${_number(cell.value as num)}</v></c>',
        );
      } else {
        buffer.write(
          '<c r="$ref" s="$style" t="inlineStr"><is><t xml:space="preserve">'
          '${_escape(cell.text)}</t></is></c>',
        );
      }
    }
    buffer.write('</row>');
  }
  buffer.write('</sheetData>');

  if (sheet.autoFilter && sheet.rowCount > sheet.headerRow + 1) {
    buffer.write(
      '<autoFilter ref="A${sheet.headerRow + 1}:$lastColumn$rowCount"/>',
    );
  }

  if (sheet.merges.isNotEmpty) {
    buffer.write('<mergeCells count="${sheet.merges.length}">');
    for (final merge in sheet.merges) {
      final start = '${_columnLetter(merge.column + 1)}${merge.row + 1}';
      final end =
          '${_columnLetter(merge.column + merge.columnSpan)}'
          '${merge.row + merge.rowSpan}';
      buffer.write('<mergeCell ref="$start:$end"/>');
    }
    buffer.write('</mergeCells>');
  }

  buffer
    ..write(
      '<pageMargins left="0.4" right="0.4" top="0.5" bottom="0.5" header="0.2" footer="0.2"/>',
    )
    ..write(
      '<pageSetup orientation="landscape" paperSize="9" fitToWidth="1" fitToHeight="0"/>',
    )
    ..write('</worksheet>');
  return buffer.toString();
}

double _defaultRowHeight(ExportSheet sheet, int rowIndex) {
  if (rowIndex == 0) return 32;
  if (rowIndex == sheet.headerRow) return 38;
  if (sheet.kind == ExportSheetKind.ledger ||
      sheet.kind == ExportSheetKind.payments) {
    return 28;
  }
  return 22;
}

int _styleIndex(CellStyle style) => switch (style) {
  CellStyle.normal => 13,
  CellStyle.title => 1,
  CellStyle.subtitle => 2,
  CellStyle.header => 3,
  CellStyle.money => 4,
  CellStyle.percent => 5,
  CellStyle.center => 6,
  CellStyle.totalLabel => 7,
  CellStyle.totalMoney => 8,
  CellStyle.wrap => 9,
  CellStyle.note => 10,
  CellStyle.danger => 11,
  CellStyle.label => 12,
};

String _columnLetter(int index) {
  var value = index;
  var result = '';
  while (value > 0) {
    final remainder = (value - 1) % 26;
    result = String.fromCharCode(65 + remainder) + result;
    value = (value - 1) ~/ 26;
  }
  return result;
}

String _number(num value) {
  if (value is int) return '$value';
  if (value == 0) return '0';
  final fixed = value.toStringAsFixed(6);
  final trimmed = fixed
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
  return trimmed.isEmpty || trimmed == '-' ? '0' : trimmed;
}

String _escape(Object? value) {
  return (value?.toString() ?? '')
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;')
      .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');
}

String _styles() {
  return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
<numFmts count="1"><numFmt numFmtId="164" formatCode="0.00&quot;%&quot;"/></numFmts>
<fonts count="7">
<font><sz val="11"/><color rgb="FF2C221A"/><name val="Nirmala UI"/><family val="2"/></font>
<font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Nirmala UI"/><family val="2"/></font>
<font><b/><sz val="16"/><color rgb="FF7A2E2A"/><name val="Nirmala UI"/><family val="2"/></font>
<font><i/><sz val="9"/><color rgb="FF7B6A58"/><name val="Nirmala UI"/><family val="2"/></font>
<font><b/><sz val="11"/><color rgb="FF7A2E2A"/><name val="Nirmala UI"/><family val="2"/></font>
<font><b/><sz val="11"/><color rgb="FFB3261E"/><name val="Nirmala UI"/><family val="2"/></font>
<font><sz val="10"/><color rgb="FF7B6A58"/><name val="Nirmala UI"/><family val="2"/></font>
</fonts>
<fills count="5">
<fill><patternFill patternType="none"/></fill>
<fill><patternFill patternType="gray125"/></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FF7A2E2A"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFF7EEDF"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFF0E2C4"/><bgColor indexed="64"/></patternFill></fill>
</fills>
<borders count="4">
<border><left/><right/><top/><bottom/><diagonal/></border>
<border><left/><right/><top/><bottom style="thin"><color rgb="FFE6D6C1"/></bottom><diagonal/></border>
<border><left style="thin"><color rgb="FFE6D6C1"/></left><right style="thin"><color rgb="FFE6D6C1"/></right><top style="thin"><color rgb="FFE6D6C1"/></top><bottom style="thin"><color rgb="FFE6D6C1"/></bottom><diagonal/></border>
<border><left/><right/><top style="medium"><color rgb="FF7A2E2A"/></top><bottom style="thin"><color rgb="FFE6D6C1"/></bottom><diagonal/></border>
</borders>
<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
<cellXfs count="14">
<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
<xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
<xf numFmtId="0" fontId="3" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="center" wrapText="1"/></xf>
<xf numFmtId="0" fontId="1" fillId="2" borderId="2" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>
<xf numFmtId="4" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyBorder="1" applyAlignment="1"><alignment horizontal="right" vertical="top"/></xf>
<xf numFmtId="164" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="top"/></xf>
<xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="top" wrapText="1"/></xf>
<xf numFmtId="0" fontId="4" fillId="3" borderId="3" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
<xf numFmtId="4" fontId="4" fillId="3" borderId="3" xfId="0" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="right" vertical="center"/></xf>
<xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="top" wrapText="1"/></xf>
<xf numFmtId="0" fontId="6" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="top" wrapText="1"/></xf>
<xf numFmtId="0" fontId="5" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="top" wrapText="1"/></xf>
<xf numFmtId="0" fontId="4" fillId="4" borderId="2" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
<xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="top"/></xf>
</cellXfs>
<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
<dxfs count="0"/>
<tableStyles count="0" defaultTableStyle="TableStyleMedium2" defaultPivotStyle="PivotStyleLight16"/>
</styleSheet>''';
}
