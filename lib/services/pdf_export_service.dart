import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class ConversationPdfMessage {
  final String role;
  final String content;

  const ConversationPdfMessage({
    required this.role,
    required this.content,
  });
}

class PdfExportService {
  PdfExportService._();

  static Future<Uint8List> createConversation({
    required String title,
    required List<ConversationPdfMessage> messages,
  }) async {
    final regularData =
        await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/NotoSans-Bold.ttf');

    final regularFont = pw.Font.ttf(regularData);
    final boldFont = pw.Font.ttf(boldData);
    final document = pw.Document(
      title: title,
      author: 'Mafix AI',
      subject: 'Mafix AI conversation export',
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(42, 48, 42, 48),
        maxPages: 100,
        theme: pw.ThemeData.withFont(
          base: regularFont,
          bold: boldFont,
        ),
        header: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          padding: const pw.EdgeInsets.only(bottom: 8),
          child: pw.Text(
            'MAFIX AI',
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 9,
              color: const PdfColor(0.35, 0.42, 0.47),
            ),
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.center,
          padding: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: pw.TextStyle(
              font: regularFont,
              fontSize: 8,
              color: const PdfColor(0.38, 0.38, 0.38),
            ),
          ),
        ),
        build: (context) {
          final widgets = <pw.Widget>[
            pw.Text(
              title,
              style: pw.TextStyle(
                font: boldFont,
                fontSize: 20,
                color: const PdfColor(0.12, 0.18, 0.22),
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Text(
              'Exported from Mafix AI • ${DateTime.now().toLocal()}',
              style: pw.TextStyle(
                font: regularFont,
                fontSize: 8,
                color: const PdfColor(0.38, 0.38, 0.38),
              ),
            ),
            pw.SizedBox(height: 18),
          ];

          for (var i = 0; i < messages.length; i++) {
            final message = messages[i];
            widgets.add(
              pw.Text(
                message.role,
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 10,
                  color: message.role == 'You'
                      ? const PdfColor(0.24, 0.25, 0.62)
                      : const PdfColor(0.0, 0.35, 0.33),
                ),
              ),
            );
            widgets.add(pw.SizedBox(height: 4));
            widgets.add(
              pw.Text(
                message.content,
                style: pw.TextStyle(
                  font: regularFont,
                  fontSize: 10,
                  lineSpacing: 3,
                  color: const PdfColor(0.13, 0.13, 0.13),
                ),
              ),
            );
            widgets.add(pw.SizedBox(height: 12));
            if (i != messages.length - 1) {
              widgets.add(
                pw.Divider(
                  color: const PdfColor(0.82, 0.82, 0.82),
                  thickness: 0.5,
                ),
              );
              widgets.add(pw.SizedBox(height: 8));
            }
          }

          return widgets;
        },
      ),
    );

    return Uint8List.fromList(await document.save());
  }
}
