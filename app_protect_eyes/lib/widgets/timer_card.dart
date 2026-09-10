import 'package:flutter/material.dart';

class TimerCard extends StatelessWidget {
  final int workSeconds;
  final int maxWorkSeconds;
  final String statusMessage;
  final VoidCallback onReset;

  const TimerCard({
    super.key,
    required this.workSeconds,
    required this.maxWorkSeconds,
    required this.statusMessage,
    required this.onReset,
  });

  String _formatTime(int seconds) {
    int m = seconds ~/ 60;
    int s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final bool isWarning = workSeconds >= maxWorkSeconds;
    final double progress = maxWorkSeconds > 0 ? (workSeconds / maxWorkSeconds) : 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      isWarning ? Icons.warning_amber_rounded : Icons.hourglass_top_rounded,
                      color: isWarning ? Colors.redAccent : const Color(0xFF14B8A6),
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isWarning ? "ĐÃ ĐẾN LÚC NGHỈ NGƠI" : "Hạn định Nhìn màn hình",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isWarning ? Colors.redAccent : Colors.white70,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white60),
                tooltip: "Đặt lại phiên làm việc",
                onPressed: onReset,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: CircularProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  strokeWidth: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  color: isWarning ? Colors.redAccent : const Color(0xFF0D9488),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatTime(workSeconds),
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  Text(
                    "/ ${_formatTime(maxWorkSeconds)}",
                    style: const TextStyle(fontSize: 13, color: Colors.white54),
                  ),
                ],
              )
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isWarning ? Colors.redAccent.withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isWarning ? Colors.redAccent.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.05),
              ),
            ),
            child: Text(
              statusMessage,
              style: TextStyle(
                color: isWarning ? Colors.redAccent : Colors.tealAccent,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
