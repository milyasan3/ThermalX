import 'dart:typed_data';
import 'package:pdfx/pdfx.dart';
import 'package:image/image.dart' as img;
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

class PdfConverterService {
  // Lebar kertas thermal 80mm pada 203 dpi = 576 piksel
  static const int targetWidth = 576;

  /// Merender seluruh halaman PDF menjadi daftar byte perintah ESC/POS
  static Future<List<List<int>>> convertPdfToEscPos({
    required String filePath,
    required double brightness, // -100 s/d 100 (default 0)
    required double contrast,   // 0.5 s/d 2.5 (default 1.2)
    bool autoCrop = true,
    bool autoCut = true,
  }) async {
    final document = await PdfDocument.openFile(filePath);
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    final List<List<int>> pagesBytes = [];

    for (int i = 1; i <= document.pagesCount; i++) {
      final page = await document.getPage(i);
      // Render dengan resolusi tinggi (scale 3) agar barcode & teks tajam
      final pageImage = await page.render(
        width: page.width * 3,
        height: page.height * 3,
        format: PdfPageImageFormat.png,
        backgroundColor: '#FFFFFF',
      );
      await page.close();

      if (pageImage == null) continue;

      img.Image? decoded = img.decodeImage(pageImage.bytes);
      if (decoded == null) continue;

      // 1. Auto-Crop margin putih kosong agar resi pas di 80mm
      if (autoCrop) {
        decoded = _cropWhiteMargins(decoded);
      }

      // 2. Resize proporsional ke lebar 576 piksel
      img.Image resized = img.copyResize(
        decoded,
        width: targetWidth,
        interpolation: img.Interpolation.cubic,
      );

      // 3. Penyesuaian Brightness & Contrast
      final double normBrightness = (brightness / 100.0) + 1.0; // adjustColor uses factor
      resized = img.adjustColor(
        resized,
        brightness: normBrightness,
        contrast: contrast,
      );

      // 4. Ubah ke Grayscale & threshold hitam-putih tegas untuk thermal
      resized = img.grayscale(resized);
      for (final pixel in resized) {
        final luma = pixel.r; // sudah grayscale, r==g==b
        if (luma < 165) {
          pixel.setRgb(0, 0, 0);
        } else {
          pixel.setRgb(255, 255, 255);
        }
      }

      List<int> bytes = [];
      bytes += generator.imageRaster(resized);
      bytes += generator.feed(2);
      if (autoCut) {
        bytes += generator.cut();
      }
      pagesBytes.add(bytes);
    }

    await document.close();
    return pagesBytes;
  }

  /// Memangkas area putih kosong di sekeliling tinta
  static img.Image _cropWhiteMargins(img.Image src, {int threshold = 240, int padding = 10}) {
    int minX = src.width;
    int minY = src.height;
    int maxX = 0;
    int maxY = 0;

    for (int y = 0; y < src.height; y++) {
      for (int x = 0; x < src.width; x++) {
        final p = src.getPixel(x, y);
        if (p.r < threshold || p.g < threshold || p.b < threshold) {
          if (x < minX) minX = x;
          if (y < minY) minY = y;
          if (x > maxX) maxX = x;
          if (y > maxY) maxY = y;
        }
      }
    }

    if (maxX <= minX || maxY <= minY) return src;

    minX = (minX - padding).clamp(0, src.width - 1);
    minY = (minY - padding).clamp(0, src.height - 1);
    maxX = (maxX + padding).clamp(0, src.width - 1);
    maxY = (maxY + padding).clamp(0, src.height - 1);

    return img.copyCrop(
      src,
      x: minX,
      y: minY,
      width: (maxX - minX + 1),
      height: (maxY - minY + 1),
    );
  }
}
