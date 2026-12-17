import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../core/nepali_text.dart';
import 'export_model.dart';

/// Writes an OpenDocument Spreadsheet (.ods) that opens in LibreOffice,
/// OpenOffice and most office suites. ODF is the format asked for by many
/// Nepali government and co-operative offices.
Uint8List buildOds(ExportBook book) {
  final archive = Archive();
  final mimetype = ArchiveFile.bytes(
    'mimetype',
    utf8.encode('application/vnd.oasis.opendocument.spreadsheet'),
  );
  // The ODF spec requires the mimetype entry first and uncompressed.
  mimetype.compression = CompressionType.none;
  archive.add(mimetype);

  void add(String name, String content) {
    archive.add(ArchiveFile.string(name, content));
  }

  add('content.xml', _content(book));
  add('styles.xml', _styles());
  add('meta.xml', _meta(book));
  add('settings.xml', _settings());
  add('META-INF/manifest.xml', _manifest());

  return Uint8List.fromList(ZipEncoder().encode(archive));
}

String _content(ExportBook book) {
  final buffer = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8"?>')
    ..write(
      '<office:document-content '
      'xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" '
      'xmlns:style="urn:oasis:names:tc:opendocument:xmlns:style:1.0" '
      'xmlns:text="urn:oasis:names:tc:opendocument:xmlns:text:1.0" '
      'xmlns:table="urn:oasis:names:tc:opendocument:xmlns:table:1.0" '
      'xmlns:fo="urn:oasis:names:tc:opendocument:xmlns:xsl-fo-compatible:1.0" '
      'xmlns:number="urn:oasis:names:tc:opendocument:xmlns:datastyle:1.0" '
      'xmlns:svg="urn:oasis:names:tc:opendocument:xmlns:svg-compatible:1.0" '
      'xmlns:of="urn:oasis:names:tc:opendocument:xmlns:of:1.2" '
      'xmlns:calcext="urn:org:documentfoundation:names:experimental:calc:xmlns:calcext:1.0" '
      'office:version="1.2">',
    )
    ..write('<office:scripts/>')
    ..write('<office:font-face-decls>')
    ..write(
      '<style:font-face style:name="Noto Sans Devanagari" '
      'svg:font-family="&apos;Noto Sans Devanagari&apos;" '
      'style:font-family-generic="swiss" style:font-pitch="variable"/>',
    )
    ..write('</office:font-face-decls>')
    ..write('<office:automatic-styles>')
    ..write(_numberStyles())
    ..write(_rowStyles())
    ..write(_cellStyles());

  // Column styles are per sheet because widths differ.
  for (var sheetIndex = 0; sheetIndex < book.sheets.length; sheetIndex++) {
    final sheet = book.sheets[sheetIndex];
    for (var column = 0; column < sheet.columnCount; column++) {
      final width = column < sheet.widths.length ? sheet.widths[column] : 14;
      final cm = (width * 0.21).clamp(1.3, 12.0);
      buffer.write(
        '<style:style style:name="co${sheetIndex}_$column" style:family="table-column">'
        '<style:table-column-properties style:column-width="${cm.toStringAsFixed(2)}cm"/>'
        '</style:style>',
      );
    }
  }
  buffer
    ..write('</office:automatic-styles>')
    ..write('<office:body><office:spreadsheet>')
    ..write(
      '<table:calculation-settings table:automatic-find-labels="false" table:use-regular-expressions="false"/>',
    );

  for (var sheetIndex = 0; sheetIndex < book.sheets.length; sheetIndex++) {
    buffer.write(_sheet(book.sheets[sheetIndex], sheetIndex));
  }

  buffer
    ..write('</office:spreadsheet></office:body>')
    ..write('</office:document-content>');
  return buffer.toString();
}

String _sheet(ExportSheet sheet, int sheetIndex) {
  final buffer = StringBuffer()
    ..write(
      '<table:table table:name="${_escape(sheet.name)}">',
    );

  for (var column = 0; column < sheet.columnCount; column++) {
    buffer.write(
      '<table:table-column table:style-name="co${sheetIndex}_$column" '
      'table:number-columns-repeated="1"/>',
    );
  }

  final starts = <String, CellMerge>{};
  final covered = <String>{};
  for (final merge in sheet.merges) {
    starts['${merge.row}:${merge.column}'] = merge;
    for (var r = merge.row; r < merge.row + merge.rowSpan; r++) {
      for (var c = merge.column; c < merge.column + merge.columnSpan; c++) {
        if (r == merge.row && c == merge.column) continue;
        covered.add('$r:$c');
      }
    }
  }

  final headerRows = sheet.freezeRows;
  if (headerRows > 0) buffer.write('<table:table-header-rows>');

  for (var rowIndex = 0; rowIndex < sheet.rows.length; rowIndex++) {
    final row = sheet.rows[rowIndex];
    final rowStyle = _rowStyleName(sheet, rowIndex);
    buffer.write('<table:table-row table:style-name="$rowStyle">');

    for (var column = 0; column < sheet.columnCount; column++) {
      final key = '$rowIndex:$column';
      if (covered.contains(key)) {
        buffer.write('<table:covered-table-cell/>');
        continue;
      }
      final merge = starts[key];
      final cell = column < row.length ? row[column] : const ExportCell('');
      buffer.write(
        _cell(
          cell,
          columnSpan: merge?.columnSpan ?? 1,
          rowSpan: merge?.rowSpan ?? 1,
        ),
      );
    }
    buffer.write('</table:table-row>');

    if (headerRows > 0 && rowIndex + 1 == headerRows) {
      buffer.write('</table:table-header-rows>');
    }
  }
  if (headerRows > 0 && headerRows >= sheet.rows.length) {
    buffer.write('</table:table-header-rows>');
  }

  buffer.write('</table:table>');
  return buffer.toString();
}

String _cell(ExportCell cell, {int columnSpan = 1, int rowSpan = 1}) {
  final attrs = StringBuffer()
    ..write(' table:style-name="${_cellStyleName(cell.style)}"');
  if (columnSpan > 1) {
    attrs.write(' table:number-columns-spanned="$columnSpan"');
  }
  if (rowSpan > 1) {
    attrs.write(' table:number-rows-spanned="$rowSpan"');
  }

  if (cell.isEmpty) {
    return '<table:table-cell$attrs/>';
  }
  if (cell.isNumber) {
    final number = cell.value as num;
    final display = _numberDisplay(cell.style, number);
    return '<table:table-cell$attrs office:value-type="float" '
        'office:value="${_numberValue(number)}"><text:p>$display</text:p>'
        '</table:table-cell>';
  }
  return '<table:table-cell$attrs office:value-type="string">'
      '<text:p>${_text(cell.text)}</text:p></table:table-cell>';
}

String _numberDisplay(CellStyle style, num number) {
  return switch (style) {
    CellStyle.money || CellStyle.totalMoney => formatMoney(
      number,
      symbol: false,
      nepali: false,
    ),
    CellStyle.percent => '${number.toStringAsFixed(2)}%',
    CellStyle.center => formatNumber(number, nepali: false),
    _ => _numberValue(number),
  };
}

String _numberValue(num value) {
  if (value is int) return '$value';
  if (value == 0) return '0';
  final fixed = value.toStringAsFixed(6);
  final trimmed = fixed
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
  return trimmed.isEmpty || trimmed == '-' ? '0' : trimmed;
}

String _rowStyleName(ExportSheet sheet, int rowIndex) {
  if (rowIndex == 0) return 'roTitle';
  if (rowIndex == sheet.headerRow) return 'roHeader';
  if (sheet.kind == ExportSheetKind.ledger ||
      sheet.kind == ExportSheetKind.payments) {
    return 'roData';
  }
  if (sheet.kind == ExportSheetKind.legal) return 'roLegal';
  return 'roNormal';
}

String _cellStyleName(CellStyle style) => switch (style) {
  CellStyle.normal => 'ceText',
  CellStyle.title => 'ceTitle',
  CellStyle.subtitle => 'ceSubtitle',
  CellStyle.header => 'ceHeader',
  CellStyle.money => 'ceMoney',
  CellStyle.percent => 'cePercent',
  CellStyle.center => 'ceCenter',
  CellStyle.totalLabel => 'ceTotalLabel',
  CellStyle.totalMoney => 'ceTotalMoney',
  CellStyle.wrap => 'ceWrap',
  CellStyle.note => 'ceNote',
  CellStyle.danger => 'ceDanger',
  CellStyle.label => 'ceLabel',
};

String _numberStyles() {
  return '<number:number-style style:name="Nmoney">'
      '<number:number number:decimal-places="2" number:min-decimal-places="2" '
      'number:min-integer-digits="1" number:grouping="true"/>'
      '</number:number-style>'
      '<number:number-style style:name="Npercent">'
      '<number:number number:decimal-places="2" number:min-decimal-places="2" '
      'number:min-integer-digits="1"/>'
      '<number:text>%</number:text>'
      '</number:number-style>';
}

String _rowStyles() {
  String row(String name, String height, {bool optimal = false}) =>
      '<style:style style:name="$name" style:family="table-row">'
      '<style:table-row-properties style:row-height="$height" '
      'style:use-optimal-row-height="${optimal ? 'true' : 'false'}"/>'
      '</style:style>';
  return row('roTitle', '1.15cm') +
      row('roHeader', '1.05cm') +
      row('roData', '0.72cm') +
      row('roNormal', '0.58cm') +
      row('roLegal', '1.2cm', optimal: true);
}

String _cellStyles() {
  const base =
      'style:parent-style-name="Default" style:family="table-cell"';
  const text = 'style:font-name="Noto Sans Devanagari"';
  String cell(
    String name,
    String cellProps,
    String paragraphProps,
    String textProps, {
    String dataStyle = '',
  }) {
    final data = dataStyle.isEmpty ? '' : ' style:data-style-name="$dataStyle"';
    return '<style:style style:name="$name" $base$data>'
        '<style:table-cell-properties $cellProps/>'
        '<style:paragraph-properties $paragraphProps/>'
        '<style:text-properties $text $textProps/>'
        '</style:style>';
  }

  const border = 'fo:border-bottom="0.5pt solid #E6D6C1"';
  const padding = 'fo:padding="0.07cm"';

  return cell(
        'ceText',
        '$border $padding style:vertical-align="top"',
        'fo:margin-top="0cm" fo:margin-bottom="0cm"',
        'fo:font-size="10pt" fo:color="#2C221A"',
      ) +
      cell(
        'ceTitle',
        '$padding style:vertical-align="middle"',
        'fo:margin-top="0cm" fo:margin-bottom="0cm"',
        'fo:font-size="16pt" fo:font-weight="bold" fo:color="#7A2E2A"',
      ) +
      cell(
        'ceSubtitle',
        '$padding style:vertical-align="middle"',
        'fo:margin-top="0cm" fo:margin-bottom="0cm" fo:wrap-option="wrap"',
        'fo:font-size="9pt" fo:font-style="italic" fo:color="#7B6A58"',
      ) +
      cell(
        'ceHeader',
        'fo:background-color="#7A2E2A" fo:border="0.5pt solid #7A2E2A" '
            'fo:padding="0.09cm" style:vertical-align="middle"',
        'fo:text-align="center" fo:wrap-option="wrap" '
            'fo:margin-top="0cm" fo:margin-bottom="0cm"',
        'fo:font-size="10pt" fo:font-weight="bold" fo:color="#FFFFFF"',
      ) +
      cell(
        'ceMoney',
        '$border $padding style:vertical-align="top"',
        'fo:text-align="end" fo:margin-top="0cm" fo:margin-bottom="0cm"',
        'fo:font-size="10pt" fo:color="#2C221A"',
        dataStyle: 'Nmoney',
      ) +
      cell(
        'cePercent',
        '$border $padding style:vertical-align="top"',
        'fo:text-align="center" fo:margin-top="0cm" fo:margin-bottom="0cm"',
        'fo:font-size="10pt" fo:color="#2C221A"',
        dataStyle: 'Npercent',
      ) +
      cell(
        'ceCenter',
        '$border $padding style:vertical-align="top"',
        'fo:text-align="center" fo:wrap-option="wrap" '
            'fo:margin-top="0cm" fo:margin-bottom="0cm"',
        'fo:font-size="10pt" fo:color="#2C221A"',
      ) +
      cell(
        'ceTotalLabel',
        'fo:background-color="#F7EEDF" fo:border-top="1pt solid #7A2E2A" '
            '$border $padding style:vertical-align="middle"',
        'fo:margin-top="0cm" fo:margin-bottom="0cm"',
        'fo:font-size="10pt" fo:font-weight="bold" fo:color="#7A2E2A"',
      ) +
      cell(
        'ceTotalMoney',
        'fo:background-color="#F7EEDF" fo:border-top="1pt solid #7A2E2A" '
            '$border $padding style:vertical-align="middle"',
        'fo:text-align="end" fo:margin-top="0cm" fo:margin-bottom="0cm"',
        'fo:font-size="10pt" fo:font-weight="bold" fo:color="#7A2E2A"',
        dataStyle: 'Nmoney',
      ) +
      cell(
        'ceWrap',
        '$border $padding style:vertical-align="top"',
        'fo:wrap-option="wrap" fo:margin-top="0cm" fo:margin-bottom="0cm"',
        'fo:font-size="9.5pt" fo:color="#2C221A"',
      ) +
      cell(
        'ceNote',
        '$padding style:vertical-align="top"',
        'fo:wrap-option="wrap" fo:margin-top="0cm" fo:margin-bottom="0cm"',
        'fo:font-size="9pt" fo:color="#7B6A58"',
      ) +
      cell(
        'ceDanger',
        'fo:background-color="#FBE7E4" fo:border="0.5pt solid #B3261E" '
            'fo:padding="0.1cm" style:vertical-align="middle"',
        'fo:wrap-option="wrap" fo:margin-top="0cm" fo:margin-bottom="0cm"',
        'fo:font-size="9.5pt" fo:font-weight="bold" fo:color="#B3261E"',
      ) +
      cell(
        'ceLabel',
        'fo:background-color="#F0E2C4" fo:border="0.5pt solid #E6D6C1" '
            'fo:padding="0.08cm" style:vertical-align="middle"',
        'fo:margin-top="0cm" fo:margin-bottom="0cm"',
        'fo:font-size="10pt" fo:font-weight="bold" fo:color="#7A2E2A"',
      );
}

String _styles() {
  return '<?xml version="1.0" encoding="UTF-8"?>'
      '<office:document-styles '
      'xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" '
      'xmlns:style="urn:oasis:names:tc:opendocument:xmlns:style:1.0" '
      'xmlns:fo="urn:oasis:names:tc:opendocument:xmlns:xsl-fo-compatible:1.0" '
      'xmlns:svg="urn:oasis:names:tc:opendocument:xmlns:svg-compatible:1.0" '
      'xmlns:text="urn:oasis:names:tc:opendocument:xmlns:text:1.0" '
      'office:version="1.2">'
      '<office:font-face-decls>'
      '<style:font-face style:name="Noto Sans Devanagari" '
      'svg:font-family="&apos;Noto Sans Devanagari&apos;" '
      'style:font-family-generic="swiss" style:font-pitch="variable"/>'
      '</office:font-face-decls>'
      '<office:styles>'
      '<style:default-style style:family="table-cell">'
      '<style:table-cell-properties fo:padding="0.06cm" style:vertical-align="top"/>'
      '<style:paragraph-properties fo:margin-top="0cm" fo:margin-bottom="0cm"/>'
      '<style:text-properties style:font-name="Noto Sans Devanagari" '
      'fo:font-size="10pt" fo:color="#2C221A"/>'
      '</style:default-style>'
      '<style:style style:name="Default" style:family="table-cell"/>'
      '</office:styles>'
      '<office:automatic-styles>'
      '<style:page-layout style:name="pm1">'
      '<style:page-layout-properties fo:page-width="29.7cm" fo:page-height="21cm" '
      'style:print-orientation="landscape" fo:margin-top="0.8cm" '
      'fo:margin-bottom="0.8cm" fo:margin-left="0.8cm" fo:margin-right="0.8cm"/>'
      '</style:page-layout>'
      '</office:automatic-styles>'
      '<office:master-styles>'
      '<style:master-page style:name="Default" style:page-layout-name="pm1"/>'
      '</office:master-styles>'
      '</office:document-styles>';
}

String _meta(ExportBook book) {
  final stamp = book.createdAt.toUtc().toIso8601String();
  return '<?xml version="1.0" encoding="UTF-8"?>'
      '<office:document-meta '
      'xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" '
      'xmlns:meta="urn:oasis:names:tc:opendocument:xmlns:meta:1.0" '
      'xmlns:dc="http://purl.org/dc/elements/1.1/" '
      'office:version="1.2">'
      '<office:meta>'
      '<meta:generator>Sapati Khata 1.0</meta:generator>'
      '<dc:title>${_escape(book.title)}</dc:title>'
      '<dc:creator>Sapati Khata</dc:creator>'
      '<meta:creation-date>$stamp</meta:creation-date>'
      '<dc:date>$stamp</dc:date>'
      '</office:meta>'
      '</office:document-meta>';
}

String _settings() {
  return '<?xml version="1.0" encoding="UTF-8"?>'
      '<office:document-settings '
      'xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" '
      'xmlns:config="urn:oasis:names:tc:opendocument:xmlns:config:1.0" '
      'office:version="1.2">'
      '<office:settings>'
      '<config:config-item-set config:name="ooo:view-settings">'
      '<config:config-item config:name="ViewAreaTop" config:type="long">0</config:config-item>'
      '<config:config-item config:name="ViewAreaLeft" config:type="long">0</config:config-item>'
      '<config:config-item config:name="VisibleAreaWidth" config:type="long">24000</config:config-item>'
      '<config:config-item config:name="VisibleAreaHeight" config:type="long">14000</config:config-item>'
      '</config:config-item-set>'
      '</office:settings>'
      '</office:document-settings>';
}

String _manifest() {
  return '<?xml version="1.0" encoding="UTF-8"?>'
      '<manifest:manifest '
      'xmlns:manifest="urn:oasis:names:tc:opendocument:xmlns:manifest:1.0" '
      'manifest:version="1.2">'
      '<manifest:file-entry manifest:full-path="/" '
      'manifest:media-type="application/vnd.oasis.opendocument.spreadsheet"/>'
      '<manifest:file-entry manifest:full-path="content.xml" manifest:media-type="text/xml"/>'
      '<manifest:file-entry manifest:full-path="styles.xml" manifest:media-type="text/xml"/>'
      '<manifest:file-entry manifest:full-path="meta.xml" manifest:media-type="text/xml"/>'
      '<manifest:file-entry manifest:full-path="settings.xml" manifest:media-type="text/xml"/>'
      '</manifest:manifest>';
}

String _text(String value) =>
    _escape(value).replaceAll('\n', '<text:line-break/>');

String _escape(Object? value) {
  return (value?.toString() ?? '')
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;')
      .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');
}
