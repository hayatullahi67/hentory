import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../theme/app_colors.dart';

/// A small coloured pill.
class Pill extends StatelessWidget {
  final String text;
  final Color color;

  const Pill(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}

/// A QR with its typed code underneath, on white so any camera reads it.
class CodeQr extends StatelessWidget {
  final String data;
  final String code;
  final bool faded;
  final double size;

  const CodeQr({super.key, required this.data, required this.code, this.faded = false, this.size = 190});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Opacity(
          opacity: faded ? 0.35 : 1,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: QrImageView(data: data, size: size, backgroundColor: Colors.white),
          ),
        ),
        const SizedBox(height: 12),
        SelectableText(code, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 5)),
      ],
    );
  }
}

/// A grey box of "label: value" rows.
class DetailsBox extends StatelessWidget {
  final Map<String, String> rows;

  const DetailsBox({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (final row in rows.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 92, child: Text(row.key, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary))),
                  Expanded(child: Text(row.value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
