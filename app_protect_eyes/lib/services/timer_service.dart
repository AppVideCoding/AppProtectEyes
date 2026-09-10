import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';

import 'package:local_notifier/local_notifier.dart';
import 'package:window_manager/window_manager.dart';

enum SoundOption { system, custom }

class TimerService extends ChangeNotifier {
  int workSeconds = 0;
  int awaySeconds = 0;

  static const int kDefaultWorkSeconds = 1200;
  static const int kTestWorkSeconds = 10;
  static const int kBreakDurationSeconds = 20;

  bool useTestTime = false;
  bool soundEnabled = true;

  SoundOption soundOption = SoundOption.system;
  String? customSoundPath;
  String? customSoundName;

  final AudioPlayer _audioPlayer = AudioPlayer();
  bool isPlayingSound = false;

  // ===== Background Music (Study With Me) =====
  final AudioPlayer _bgMusicPlayer = AudioPlayer();
  bool bgMusicEnabled = false;
  bool isBgMusicPlaying = false;
  double bgMusicVolume = 0.3; // 0.0 - 1.0
  String? bgMusicPath;
  String? bgMusicName;
  bool _bgMusicWasPlayingBeforeBreak = false;

  TimerService() {
    _audioPlayer.onPlayerStateChanged.listen((state) {
      final playing = state == PlayerState.playing;
      if (isPlayingSound != playing) {
        isPlayingSound = playing;
        notifyListeners();
      }
    });

    _bgMusicPlayer.onPlayerStateChanged.listen((state) {
      final playing = state == PlayerState.playing;
      if (isBgMusicPlaying != playing) {
        isBgMusicPlaying = playing;
        notifyListeners();
      }
    });

    // Khi nhạc nền hết bài -> tự động lặp lại
    _bgMusicPlayer.onPlayerComplete.listen((_) {
      if (bgMusicEnabled && bgMusicPath != null) {
        _bgMusicPlayer.play(DeviceFileSource(bgMusicPath!));
      }
    });
  }

  void _showDesktopNotification(String title, String body) {
    try {
      LocalNotification notification = LocalNotification(
        title: title,
        body: body,
      );
      notification.onClick = () {
        windowManager.show().then((_) => windowManager.focus());
      };
      notification.show();
    } catch (e) {
      debugPrint('Error showing desktop notification: $e');
    }
  }

  int get maxWorkSeconds => useTestTime ? kTestWorkSeconds : kDefaultWorkSeconds;
  bool get isBreakActive => workSeconds >= maxWorkSeconds;

  int totalSuccessfulRests = 0;
  int totalWarningTriggered = 0;

  Timer? _workTimer;

  void startWorkTimer(bool Function() checkIsLookingAtScreen) {
    _workTimer?.cancel();
    _workTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final prevWork = workSeconds;
      final prevAway = awaySeconds;

      bool isLooking = checkIsLookingAtScreen();
      if (isLooking) {
        awaySeconds = 0;
        if (workSeconds < maxWorkSeconds) {
          workSeconds++;
          if (workSeconds == maxWorkSeconds) {
            totalWarningTriggered++;
            // Tạm dừng nhạc nền khi đến giờ nghỉ
            _pauseBgMusicForBreak();
            playNotificationSound();
            _showDesktopNotification(
              "🛡️ ĐẾN GIỜ NGHỈ NGƠI BẢO VỆ MẮT!",
              "Bạn đã làm việc đủ thời gian. Hãy nhìn đi chỗ khác 20 giây để thư giãn mắt.",
            );
          }
        }
      } else {
        awaySeconds++;
        if (workSeconds >= maxWorkSeconds && awaySeconds >= kBreakDurationSeconds) {
          workSeconds = 0;
          awaySeconds = 0;
          totalSuccessfulRests++;
          stopSound();
          playNotificationSound();
          _showDesktopNotification(
            "🎉 HOÀN THÀNH NGHỈ NGƠI!",
            "Mắt bạn đã được thư giãn đủ 20 giây. Bắt đầu phiên làm việc mới!",
          );
          // Tự động phát lại nhạc nền khi bắt đầu phiên làm việc mới
          _resumeBgMusicAfterBreak();
        }
      }
      // Chỉ rebuild widget khi state thực sự thay đổi — tránh rebuild mỗi giây khi không có gì khác
      if (prevWork != workSeconds || prevAway != awaySeconds) {
        notifyListeners();
      }
    });
  }

  // ===== Background Music Controls =====

  void setBgMusicEnabled(bool value) {
    bgMusicEnabled = value;
    if (value) {
      // Tự phát nhạc nền nếu đã có file và đang trong phiên làm việc (chưa đến giờ nghỉ)
      if (bgMusicPath != null && !isBreakActive) {
        _playBgMusic();
      }
    } else {
      _stopBgMusic();
    }
    notifyListeners();
  }

  void setBgMusicVolume(double volume) {
    bgMusicVolume = volume.clamp(0.0, 1.0);
    _bgMusicPlayer.setVolume(bgMusicVolume);
    notifyListeners();
  }

  Future<void> pickBgMusic() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'wav', 'ogg', 'm4a', 'aac', 'flac'],
        dialogTitle: 'Chọn file nhạc nền Study With Me',
      );

      if (result != null && result.files.single.path != null) {
        bgMusicPath = result.files.single.path;
        bgMusicName = result.files.single.name;
        bgMusicEnabled = true;
        notifyListeners();
        // Phát thử ngay khi chọn file
        await _playBgMusic();
      }
    } catch (e) {
      debugPrint('Error picking background music file: $e');
    }
  }

  void clearBgMusic() {
    _stopBgMusic();
    bgMusicPath = null;
    bgMusicName = null;
    bgMusicEnabled = false;
    notifyListeners();
  }

  void toggleBgMusicPlayPause() {
    if (isBgMusicPlaying) {
      _bgMusicPlayer.pause();
    } else if (bgMusicPath != null) {
      _bgMusicPlayer.resume();
    }
  }

  Future<void> _playBgMusic() async {
    if (bgMusicPath == null || !File(bgMusicPath!).existsSync()) return;
    try {
      await _bgMusicPlayer.setVolume(bgMusicVolume);
      await _bgMusicPlayer.play(DeviceFileSource(bgMusicPath!));
    } catch (e) {
      debugPrint('Error playing background music: $e');
    }
  }

  Future<void> _stopBgMusic() async {
    try {
      await _bgMusicPlayer.stop();
    } catch (e) {
      debugPrint('Error stopping background music: $e');
    }
  }

  void _pauseBgMusicForBreak() {
    if (bgMusicEnabled && isBgMusicPlaying) {
      _bgMusicWasPlayingBeforeBreak = true;
      _bgMusicPlayer.pause();
    } else {
      _bgMusicWasPlayingBeforeBreak = false;
    }
  }

  void _resumeBgMusicAfterBreak() {
    if (bgMusicEnabled && _bgMusicWasPlayingBeforeBreak && bgMusicPath != null) {
      _bgMusicPlayer.resume();
      _bgMusicWasPlayingBeforeBreak = false;
    }
  }

  // ===== Alarm Sound Controls (existing) =====

  void resetSession() {
    workSeconds = 0;
    awaySeconds = 0;
    notifyListeners();
  }

  void setTestMode(bool value) {
    useTestTime = value;
    workSeconds = 0;
    awaySeconds = 0;
    notifyListeners();
  }

  void setSoundEnabled(bool value) {
    soundEnabled = value;
    if (!value) {
      stopSound();
    }
    notifyListeners();
  }

  void setSoundOption(SoundOption option) {
    soundOption = option;
    if (option == SoundOption.system) {
      stopSound();
    }
    notifyListeners();
  }

  Future<void> pickCustomSound() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'wav', 'ogg', 'm4a', 'aac', 'flac'],
        dialogTitle: 'Chọn file âm thanh cảnh báo',
      );

      if (result != null && result.files.single.path != null) {
        customSoundPath = result.files.single.path;
        customSoundName = result.files.single.name;
        soundOption = SoundOption.custom;
        notifyListeners();
        // Phát thử ngay khi chọn file
        await playNotificationSound();
      }
    } catch (e) {
      debugPrint('Error picking custom sound file: $e');
    }
  }

  void clearCustomSound() {
    stopSound();
    customSoundPath = null;
    customSoundName = null;
    soundOption = SoundOption.system;
    notifyListeners();
  }

  Future<void> stopSound() async {
    try {
      await _audioPlayer.stop();
    } catch (e) {
      debugPrint('Error stopping audio: $e');
    }
    isPlayingSound = false;
    notifyListeners();
  }

  Future<void> playNotificationSound() async {
    if (!soundEnabled) return;

    try {
      if (soundOption == SoundOption.custom &&
          customSoundPath != null &&
          File(customSoundPath!).existsSync()) {
        await _audioPlayer.stop();
        await _audioPlayer.play(DeviceFileSource(customSoundPath!));
      } else {
        SystemSound.play(SystemSoundType.alert);
      }
    } catch (e) {
      debugPrint('Error playing notification sound: $e');
      // Fallback nếu phát file custom lỗi
      SystemSound.play(SystemSoundType.alert);
    }
  }

  void stop() {
    _workTimer?.cancel();
  }

  @override
  void dispose() {
    stop();
    _audioPlayer.dispose();
    _bgMusicPlayer.dispose();
    super.dispose();
  }
}
