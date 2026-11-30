import 'dart:io';

import 'package:mdeps_flutter/pto/domain/pto_models.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

class ProjectPdfLabels {
  const ProjectPdfLabels({
    required this.reportTitle,
    required this.status,
    required this.description,
    required this.tasks,
    required this.completed,
    required this.pending,
    required this.evidenceYes,
    required this.evidenceNo,
    required this.chooserTitle,
  });

  final String reportTitle;
  final String status;
  final String description;
  final String tasks;
  final String completed;
  final String pending;
  final String evidenceYes;
  final String evidenceNo;
  final String chooserTitle;
}

abstract final class ProjectPdfExporter {
  static Future<ShareResult> generateAndShare({
    required Project project,
    required String projectName,
    required String projectDescription,
    required String projectStatus,
    required List<Task> tasks,
    required String Function(Task task) taskTitle,
    required ProjectPdfLabels labels,
  }) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (_) => [
          pw.Text(
            labels.reportTitle,
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            projectName,
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text('${labels.status}: $projectStatus'),
          pw.SizedBox(height: 12),
          pw.Text(
            labels.description,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(projectDescription),
          pw.SizedBox(height: 18),
          pw.Text(
            labels.tasks,
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: [labels.tasks, labels.status, labels.evidenceYes],
            data: [
              for (final task in tasks)
                [
                  taskTitle(task),
                  task.isCompleted ? labels.completed : labels.pending,
                  task.evidencePhotoPath?.isNotEmpty == true
                      ? labels.evidenceYes
                      : labels.evidenceNo,
                ],
            ],
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.blueGrey100,
            ),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            cellPadding: const pw.EdgeInsets.all(6),
          ),
        ],
      ),
    );

    final directory = await getTemporaryDirectory();
    final safeName = projectName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final file = File(
      p.join(directory.path, 'project_${project.id}_$safeName.pdf'),
    );
    await file.writeAsBytes(await document.save(), flush: true);
    return SharePlus.instance.share(
      ShareParams(
        title: labels.chooserTitle,
        subject: projectName,
        files: [XFile(file.path, mimeType: 'application/pdf')],
      ),
    );
  }
}
