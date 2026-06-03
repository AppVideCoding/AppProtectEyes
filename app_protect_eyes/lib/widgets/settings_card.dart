import 'package:flutter/material.dart';

class SettingsCard extends StatelessWidget {
  final bool useTestTime;
  final bool soundEnabled;
  final ValueChanged<bool> onTestTimeChanged;
  final ValueChanged<bool> onSoundEnabledChanged;

  const SettingsCard({
    super.key,
    required this.useTestTime,
    required this.soundEnabled,
    required this.onTestTimeChanged,
    required this.onSoundEnabledChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.settings_outlined, color: Color(0xFF14B8A6), size: 22),
              SizedBox(width: 8),
              Text(
                "Cấu hình Ứng dụng",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
              ),
            ],
          ),
          const Divider(height: 24, color: Colors.white10),
          


          // Test Mode vs Production Mode Setting
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Chế độ Thử nghiệm (Test 10s)", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  Text("Rút ngắn hạn định 20p thành 10s để kiểm thử nhanh", style: TextStyle(fontSize: 11, color: Colors.white38)),
                ],
              ),
              Switch(
                value: useTestTime,
                activeColor: const Color(0xFF14B8A6),
                onChanged: onTestTimeChanged,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Sound Alert Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Âm thanh cảnh báo", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  Text("Phát âm thanh bíp khi đến giờ nghỉ / hoàn thành", style: TextStyle(fontSize: 11, color: Colors.white38)),
                ],
              ),
              Switch(
                value: soundEnabled,
                activeColor: const Color(0xFF14B8A6),
                onChanged: onSoundEnabledChanged,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
