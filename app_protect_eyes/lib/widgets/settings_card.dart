import 'package:flutter/material.dart';
import '../services/timer_service.dart';

class SettingsCard extends StatelessWidget {
  final bool useTestTime;
  final bool soundEnabled;
  final bool isPlayingSound;
  final SoundOption soundOption;
  final String? customSoundName;
  final ValueChanged<bool> onTestTimeChanged;
  final ValueChanged<bool> onSoundEnabledChanged;
  final ValueChanged<SoundOption> onSoundOptionChanged;
  final VoidCallback onPickCustomSound;
  final VoidCallback onClearCustomSound;
  final VoidCallback onTestSound;
  final VoidCallback onStopSound;

  // Background Music props
  final bool bgMusicEnabled;
  final bool isBgMusicPlaying;
  final double bgMusicVolume;
  final String? bgMusicName;
  final ValueChanged<bool> onBgMusicEnabledChanged;
  final ValueChanged<double> onBgMusicVolumeChanged;
  final VoidCallback onPickBgMusic;
  final VoidCallback onClearBgMusic;
  final VoidCallback onToggleBgMusicPlayPause;

  const SettingsCard({
    super.key,
    required this.useTestTime,
    required this.soundEnabled,
    required this.isPlayingSound,
    required this.soundOption,
    this.customSoundName,
    required this.onTestTimeChanged,
    required this.onSoundEnabledChanged,
    required this.onSoundOptionChanged,
    required this.onPickCustomSound,
    required this.onClearCustomSound,
    required this.onTestSound,
    required this.onStopSound,
    // Background Music
    required this.bgMusicEnabled,
    required this.isBgMusicPlaying,
    required this.bgMusicVolume,
    this.bgMusicName,
    required this.onBgMusicEnabledChanged,
    required this.onBgMusicVolumeChanged,
    required this.onPickBgMusic,
    required this.onClearBgMusic,
    required this.onToggleBgMusicPlayPause,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.settings_outlined, color: Color(0xFF14B8A6), size: 22),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Cấu hình Ứng dụng",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: Colors.white10),

          // Test Mode vs Production Mode Setting
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Chế độ Thử nghiệm (Test 10s)", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    Text("Rút ngắn hạn định 20p thành 10s để kiểm thử nhanh", style: TextStyle(fontSize: 11, color: Colors.white38)),
                  ],
                ),
              ),
              Switch(
                value: useTestTime,
                activeThumbColor: const Color(0xFF14B8A6),
                onChanged: onTestTimeChanged,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Sound Alert Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Âm thanh cảnh báo", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    Text("Phát âm thanh thông báo khi đến giờ nghỉ / hoàn thành", style: TextStyle(fontSize: 11, color: Colors.white38)),
                  ],
                ),
              ),
              Switch(
                value: soundEnabled,
                activeThumbColor: const Color(0xFF14B8A6),
                onChanged: onSoundEnabledChanged,
              ),
            ],
          ),

          // Sub-options for Custom Sound when Sound is Enabled
          if (soundEnabled) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.music_note_outlined, color: Color(0xFF14B8A6), size: 18),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          "Âm thanh reo",
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white70),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isPlayingSound)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent.withValues(alpha: 0.2),
                            foregroundColor: Colors.redAccent,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.stop, size: 16),
                          label: const Text("Tắt âm", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          onPressed: onStopSound,
                        )
                      else
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF14B8A6).withValues(alpha: 0.2),
                            foregroundColor: const Color(0xFF2DD4BF),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.play_arrow, size: 16),
                          label: const Text("Nghe thử", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          onPressed: onTestSound,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text("Mặc định (System)"),
                        selected: soundOption == SoundOption.system,
                        selectedColor: const Color(0xFF0D9488),
                        onSelected: (selected) {
                          if (selected) onSoundOptionChanged(SoundOption.system);
                        },
                      ),
                      ChoiceChip(
                        label: const Text("File tự chọn (Custom)"),
                        selected: soundOption == SoundOption.custom,
                        selectedColor: const Color(0xFF0D9488),
                        onSelected: (selected) {
                          if (selected) {
                            onSoundOptionChanged(SoundOption.custom);
                            if (customSoundName == null) {
                              onPickCustomSound();
                            }
                          }
                        },
                      ),
                    ],
                  ),
                  if (soundOption == SoundOption.custom) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.audio_file_outlined, color: Colors.amberAccent, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    customSoundName ?? "Chưa chọn file âm thanh...",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: customSoundName != null ? Colors.white : Colors.white38,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white24),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.folder_open, size: 16),
                          label: const Text("Chọn file", style: TextStyle(fontSize: 12)),
                          onPressed: onPickCustomSound,
                        ),
                        if (customSoundName != null) ...[
                          const SizedBox(width: 6),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.redAccent, size: 18),
                            tooltip: "Xóa file âm thanh",
                            onPressed: onClearCustomSound,
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],

          // ===== NHẠC NỀN STUDY WITH ME =====
          const SizedBox(height: 16),
          const Divider(height: 1, color: Colors.white10),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("🎶 Nhạc nền Study With Me", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    Text(
                      "Tự phát nhạc khi làm việc, tự dừng khi nghỉ mắt",
                      style: TextStyle(fontSize: 11, color: Colors.white38),
                    ),
                  ],
                ),
              ),
              Switch(
                value: bgMusicEnabled,
                activeThumbColor: const Color(0xFF8B5CF6),
                activeTrackColor: const Color(0xFF8B5CF6).withValues(alpha: 0.3),
                onChanged: onBgMusicEnabledChanged,
              ),
            ],
          ),

          if (bgMusicEnabled) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF8B5CF6).withValues(alpha: 0.08),
                    const Color(0xFF6366F1).withValues(alpha: 0.04),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF8B5CF6).withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header: icon + title + play/pause button
                  Row(
                    children: [
                      const Icon(Icons.headphones_outlined, color: Color(0xFFA78BFA), size: 18),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          "Trình phát nhạc nền",
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFA78BFA)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (bgMusicName != null) ...[
                        const SizedBox(width: 8),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: onToggleBgMusicPlayPause,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isBgMusicPlaying ? Icons.pause : Icons.play_arrow,
                                color: const Color(0xFFA78BFA),
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Volume Slider
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        bgMusicVolume == 0 ? Icons.volume_off : (bgMusicVolume < 0.5 ? Icons.volume_down : Icons.volume_up),
                        color: const Color(0xFFA78BFA),
                        size: 18,
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderThemeData(
                            activeTrackColor: const Color(0xFF8B5CF6),
                            inactiveTrackColor: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
                            thumbColor: const Color(0xFFA78BFA),
                            overlayColor: const Color(0xFF8B5CF6).withValues(alpha: 0.1),
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                          ),
                          child: Slider(
                            value: bgMusicVolume,
                            min: 0.0,
                            max: 1.0,
                            onChanged: onBgMusicVolumeChanged,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 36,
                        child: Text(
                          "${(bgMusicVolume * 100).round()}%",
                          style: const TextStyle(fontSize: 11, color: Colors.white54),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),

                  // File picker
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                bgMusicName != null ? Icons.library_music_outlined : Icons.music_off_outlined,
                                color: bgMusicName != null ? const Color(0xFFA78BFA) : Colors.white24,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  bgMusicName ?? "Chưa chọn file nhạc nền...",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: bgMusicName != null ? Colors.white : Colors.white38,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFA78BFA),
                          side: BorderSide(color: const Color(0xFF8B5CF6).withValues(alpha: 0.3)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.folder_open, size: 16),
                        label: const Text("Chọn file", style: TextStyle(fontSize: 12)),
                        onPressed: onPickBgMusic,
                      ),
                      if (bgMusicName != null) ...[
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.redAccent, size: 18),
                          tooltip: "Xóa nhạc nền",
                          onPressed: onClearBgMusic,
                        ),
                      ],
                    ],
                  ),

                  // Status indicator
                  if (bgMusicName != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: isBgMusicPlaying ? const Color(0xFF22C55E) : Colors.white24,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            isBgMusicPlaying
                                ? "Đang phát nhạc nền..."
                                : "Nhạc nền đang tạm dừng",
                            style: TextStyle(
                              fontSize: 11,
                              color: isBgMusicPlaying ? const Color(0xFF22C55E) : Colors.white38,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
