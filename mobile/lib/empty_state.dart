import 'package:flutter/material.dart';

/// An honest "nothing here yet" card with somewhere useful to go next.
class EmptyNote extends StatelessWidget {
  final IconData icon;
  final String title, body;
  final List<(String, VoidCallback)> actions;
  final bool dark;
  const EmptyNote(
      {super.key,
      required this.icon,
      required this.title,
      required this.body,
      this.actions = const [],
      this.dark = false});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
            color: dark ? const Color(0xFF171528) : Colors.white,
            borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon,
              size: 32,
              color: dark ? const Color(0xFFC8FF4D) : const Color(0xFF7C3AED)),
          const SizedBox(height: 14),
          Text(title,
              style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: dark ? Colors.white : const Color(0xFF17121F))),
          const SizedBox(height: 5),
          Text(body,
              style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: dark
                      ? const Color(0xFFC9C4DA)
                      : const Color(0xFF5B5468))),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final a in actions)
                FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: dark
                            ? const Color(0xFFC8FF4D)
                            : const Color(0xFF17121F),
                        foregroundColor: dark
                            ? const Color(0xFF17121F)
                            : const Color(0xFFC8FF4D)),
                    onPressed: a.$2,
                    child: Text(a.$1)),
            ]),
          ],
        ]),
      );
}
