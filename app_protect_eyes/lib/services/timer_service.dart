import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TimerService extends ChangeNotifier {
  int workSeconds = 0;
  int awaySeconds = 0;

  bool useTestTime = true;
  bool soundEnabled = true;

  int get maxWorkSeconds => useTestTime ? 10 : 1200;

  int totalSuccessfulRests = 0;
  int totalWarningTriggered = 0;

  Timer? _workTimer;

  void startWorkTimer(bool Function() checkIsLookingAtScreen) {
    _workTimer?.cancel();
    _workTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      bool isLooking = checkIsLookingAtScreen();
      if (isLooking) {
        if (workSeconds < maxWorkSeconds) {
          workSeconds++;
          if (workSeconds == maxWorkSeconds) {
            totalWarningTriggered++;
            playNotificationSound();
          }
          notifyListeners();
        }
      }
    });
  }

  void handleLookingStatus(bool isLooking) {
    if (isLooking) {
      awaySeconds = 0;
    } else {
      awaySeconds += 3; // Called every 3 seconds by the detection loop
      if (workSeconds >= maxWorkSeconds && awaySeconds >= 20) {
        workSeconds = 0;
        awaySeconds = 0;
        totalSuccessfulRests++;
        playNotificationSound();
      }
    }
    notifyListeners();
  }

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
    notifyListeners();
  }

  void playNotificationSound() {
    if (soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  void stop() {
    _workTimer?.cancel();
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
