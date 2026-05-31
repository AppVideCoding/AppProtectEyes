import 'package:flutter/material.dart';

class SettingsCard extends StatelessWidget {
  final String sensitivity;
  final bool useTestTime;
  final bool soundEnabled;
  final ValueChanged<String> onSensitivityChanged;
  final ValueChanged<bool> onTestTimeChanged;
  final ValueChanged<bool> onSoundEnabledChanged;

  const SettingsCard({
    super.key,
    required this.sensitivity,
    required this.useTestTime,
    required this.soundEnabled,
    required this.onSensitivityChanged,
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
          
          // Sensitivity Setting
          const Text(
            "Độ nhạy phát hiện nhìn lệch mặt & mắt",
            style: TextStyle(fontSize: 13, color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: ["Strict", "Normal", "Relaxed"].map((mode) {
              final isSelected = sensitivity == mode;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: ChoiceChip(
                    label: Text(mode, style: TextStyle(color: isSelected ? Colors.black : Colors.white)),
                    selected: isSelected,
                    selectedColor: const Color(0xFF14B8A6),
                    backgroundColor: Colors.white.withOpacity(0.05),
                    onSelected: (bool selected) {
                      if (selected) {
                        onSensitivityChanged(mode);
                      }
                    },
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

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
