import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../theme/app_colors.dart';

/// Renders any QR code in Hentory as a crisp, printable JPEG card and shares it
/// through the phone's native share sheet (WhatsApp, email, Bluetooth, Files…).
class QrShareService {
  QrShareService._();

  /// Renders a QR card into JPEG bytes (`.jpg`).
  static Future<Uint8List> buildJpeg({
    required String qrData,
    required String code,
    required String title,
    String? subtitle,
    String? footer,
  }) async {
    const double width = 760;
    const double height = 980;
    const double qrSize = 460;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, width, height));

    // Solid white background (JPEG has no transparency and scanners love white).
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width, height),
      Paint()..color = Colors.white,
    );

    // Top brand accent strip.
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width, 16),
      Paint()..color = AppColors.brandRed,
    );

    double y = 52;

    // Brand wordmark.
    y = _drawCenteredText(
      canvas,
      'HENTORY',
      y: y,
      maxWidth: width - 80,
      style: const TextStyle(
        color: AppColors.brandRed,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: 4,
      ),
    );
    y += 10;

    // Card title (e.g. "Student Card", "Visitor Pass", "Pickup Pass").
    y = _drawCenteredText(
      canvas,
      title,
      y: y,
      maxWidth: width - 80,
      style: const TextStyle(
        color: Color(0xFF111827),
        fontSize: 34,
        fontWeight: FontWeight.w800,
      ),
    );

    if (subtitle != null && subtitle.trim().isNotEmpty) {
      y += 6;
      y = _drawCenteredText(
        canvas,
        subtitle.trim(),
        y: y,
        maxWidth: width - 80,
        maxLines: 2,
        style: const TextStyle(
          color: Color(0xFF4B5563),
          fontSize: 22,
          fontWeight: FontWeight.w500,
        ),
      );
    }

    y += 28;

    // Subtle bordered white container around the QR code.
    const double boxPadding = 24;
    const double boxSize = qrSize + boxPadding * 2;
    final boxLeft = (width - boxSize) / 2;
    final boxRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(boxLeft, y, boxSize, boxSize),
      const Radius.circular(24),
    );
    canvas.drawRRect(
      boxRect,
      Paint()
        ..color = const Color(0xFFE5E7EB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Crisp black-on-white QR code.
    final painter = QrPainter(
      data: qrData,
      version: QrVersions.auto,
      gapless: true,
      eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Colors.black),
      dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Colors.black),
    );
    canvas.save();
    canvas.translate(boxLeft + boxPadding, y + boxPadding);
    painter.paint(canvas, const Size(qrSize, qrSize));
    canvas.restore();

    y += boxSize + 30;

    // Bold readable code below the QR.
    y = _drawCenteredText(
      canvas,
      code,
      y: y,
      maxWidth: width - 80,
      style: const TextStyle(
        color: Color(0xFF111827),
        fontSize: 44,
        fontWeight: FontWeight.w900,
        letterSpacing: 8,
      ),
    );

    if (footer != null && footer.trim().isNotEmpty) {
      y += 14;
      _drawCenteredText(
        canvas,
        footer.trim(),
        y: y,
        maxWidth: width - 80,
        maxLines: 2,
        style: const TextStyle(
          color: Color(0xFF6B7280),
          fontSize: 20,
          fontWeight: FontWeight.w500,
        ),
      );
    }

    final picture = recorder.endRecording();
    final uiImage = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.rawRgba);
    uiImage.dispose();
    if (byteData == null) {
      throw StateError('Could not render QR image.');
    }

    final rawImage = img.Image.fromBytes(
      width: width.toInt(),
      height: height.toInt(),
      bytes: byteData.buffer,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    return Uint8List.fromList(img.encodeJpg(rawImage, quality: 92));
  }

  /// Renders the QR card as a `.jpg` and opens the native share sheet.
  static Future<void> shareQrJpeg({
    required String qrData,
    required String code,
    required String title,
    required String fileName,
    String? subtitle,
    String? footer,
    String? text,
    String? subject,
  }) async {
    final jpegBytes = await buildJpeg(
      qrData: qrData,
      code: code,
      title: title,
      subtitle: subtitle,
      footer: footer,
    );
    final cleanName = _sanitizeFileName(fileName);
    final jpgName = cleanName.endsWith('.jpg') ? cleanName : '$cleanName.jpg';
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(jpegBytes, name: jpgName, mimeType: 'image/jpeg')],
        fileNameOverrides: [jpgName],
        text: text,
        subject: subject ?? title,
      ),
    );
  }

  static double _drawCenteredText(
    Canvas canvas,
    String text, {
    required double y,
    required double maxWidth,
    required TextStyle style,
    int maxLines = 1,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    final dx = (maxWidth - painter.width) / 2 + 40;
    painter.paint(canvas, Offset(dx, y));
    return y + painter.height;
  }

  static String _sanitizeFileName(String name) {
    final sanitized = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_-]+'), '-').replaceAll(RegExp(r'-+'), '-').replaceAll(RegExp(r'^-|-$'), '');
    return sanitized.isEmpty ? 'hentory-qr' : sanitized;
  }
}
