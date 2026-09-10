import 'package:flutter/material.dart';

class StatsCard extends StatelessWidget {
  final int totalSuccessfulRests;
  final int totalWarningTriggered;

  const StatsCard({
    super.key,
    required this.totalSuccessfulRests,
    required this.totalWarningTriggered,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Thành công nghỉ", style: TextStyle(fontSize: 11, color: Colors.white54)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.check_circle_outline, color: Colors.greenAccent, size: 20),
                    const SizedBox(width: 6),
                    Text(
                      "$totalSuccessfulRests",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Cảnh báo phát", style: TextStyle(fontSize: 11, color: Colors.white54)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.alarm, color: Colors.redAccent, size: 20),
                    const SizedBox(width: 6),
                    Text(
                      "$totalWarningTriggered",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
