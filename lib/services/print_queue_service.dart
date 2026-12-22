import 'package:flutter/material.dart';
import 'bluetooth_service.dart';
import 'pdf_converter_service.dart';

enum PrintStatus { menunggu, memproses, mencetak, selesai, gagal }

class PrintJobItem {
  final String fileName;
  final String filePath;
  PrintStatus status;
  String? errorMessage;

  PrintJobItem({
    required this.fileName,
    required this.filePath,
    this.status = PrintStatus.menunggu,
    this.errorMessage,
  });
}

class PrintQueueService extends ChangeNotifier {
  final List<PrintJobItem> items = [];
  bool isPrinting = false;

  void addFiles(List<PrintJobItem> newItems) {
    items.addAll(newItems);
    notifyListeners();
  }

  void clearQueue() {
    if (isPrinting) return;
    items.clear();
    notifyListeners();
  }

  Future<void> startQueue({
    required BluetoothService bluetooth,
    required double brightness,
    required double contrast,
    required bool autoCrop,
    required bool autoCut,
  }) async {
    if (isPrinting || !bluetooth.isConnected) return;
    isPrinting = true;
    notifyListeners();

    for (final item in items) {
      if (item.status == PrintStatus.selesai) continue;

      try {
        item.status = PrintStatus.memproses;
        item.errorMessage = null;
        notifyListeners();

        final pagesBytes = await PdfConverterService.convertPdfToEscPos(
          filePath: item.filePath,
          brightness: brightness,
          contrast: contrast,
          autoCrop: autoCrop,
          autoCut: autoCut,
        );

        item.status = PrintStatus.mencetak;
        notifyListeners();

        for (final pageBytes in pagesBytes) {
          final ok = await bluetooth.writeBytesChunked(pageBytes);
          if (!ok) throw Exception('Gagal mengirim data ke printer Bluetooth');
          await Future.delayed(const Duration(milliseconds: 500));
        }

        item.status = PrintStatus.selesai;
      } catch (e) {
        item.status = PrintStatus.gagal;
        item.errorMessage = e.toString();
      }
      notifyListeners();
    }

    isPrinting = false;
    notifyListeners();
  }
}
