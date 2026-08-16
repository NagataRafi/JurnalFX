import 'package:flutter/material.dart';

/// TEMP DEBUG WIDGET: expandable "Lihat detail teknis" link that reveals the
/// raw exception type/message behind a friendly error banner, so the real
/// cause of a failed request can be read straight off the device instead of
/// guessed at. Remove (or collapse permanently) once the "tidak ada koneksi
/// internet" mis-categorization bug is root-caused and fixed.
class TechnicalDetailToggle extends StatefulWidget {
  final String detail;

  const TechnicalDetailToggle({super.key, required this.detail});

  @override
  State<TechnicalDetailToggle> createState() => _TechnicalDetailToggleState();
}

class _TechnicalDetailToggleState extends State<TechnicalDetailToggle> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _expanded ? 'Sembunyikan detail teknis' : 'Lihat detail teknis',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
        if (_expanded)
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.all(8),
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.06),
              borderRadius: BorderRadius.circular(6),
            ),
            child: SelectableText(
              widget.detail,
              style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
            ),
          ),
      ],
    );
  }
}
