import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:window_manager/window_manager.dart';

import 'services/eye_tracking_service.dart';
import 'services/timer_service.dart';
import 'widgets/timer_card.dart';
import 'widgets/stats_card.dart';
import 'widgets/settings_card.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    WindowOptions windowOptions = const WindowOptions(
      size: Size(950, 700),
      minimumSize: Size(800, 600),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.normal,
      title: '🛡️ Protect Eyes AI Dashboard',
    );
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  try {
    cameras = await availableCameras();
  } catch (e) {
    debugPrint('Error fetching cameras: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Protect Eyes AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF0D9488),
          secondary: Color(0xFF14B8A6),
          surface: Color(0xFF1E293B),
          error: Color(0xFFEF4444),
        ),
      ),
      home: const CameraScreen(),
    );
  }
}

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final TimerService _timerService = TimerService();
  final EyeTrackingService _eyeTrackingService = EyeTrackingService();

  @override
  void initState() {
    super.initState();
    _eyeTrackingService.initAll(cameras, () {
      _timerService.startWorkTimer(() => _eyeTrackingService.isLookingAtScreen);
      _eyeTrackingService.startDetectionLoop((isLooking) {
        _timerService.handleLookingStatus(isLooking);
      });
    });
  }

  @override
  void dispose() {
    _timerService.dispose();
    _eyeTrackingService.dispose();
    super.dispose();
  }

  String get _currentStatusMessage {
    if (!_eyeTrackingService.cameraReady || !_eyeTrackingService.aiReady) {
      return _eyeTrackingService.statusMessage;
    }
    
    if (_eyeTrackingService.gazeInfo.contains("Không tìm thấy khuôn mặt trong camera")) {
        if (_timerService.workSeconds >= _timerService.maxWorkSeconds && _timerService.awaySeconds >= 20) {
            return "🎉 Hoàn thành nghỉ ngơi! Bắt đầu phiên mới.";
        } else if (_timerService.workSeconds >= _timerService.maxWorkSeconds) {
            return "👀 Đang nghỉ ngơi tích cực: ${_timerService.awaySeconds}s / 20s";
        } else {
            return "😌 Đang nghỉ ngơi (Không thấy khuôn mặt)";
        }
    }

    bool looking = _eyeTrackingService.isLookingAtScreen;
    if (looking) {
      if (_timerService.workSeconds >= _timerService.maxWorkSeconds) {
        return "⚠️ Nhìn đi chỗ khác 20 giây để bảo vệ mắt!";
      } else {
        return "👁️ Bạn đang tập trung nhìn màn hình";
      }
    } else {
      if (_timerService.workSeconds >= _timerService.maxWorkSeconds && _timerService.awaySeconds >= 20) {
        return "🎉 Hoàn thành nghỉ ngơi! Bắt đầu phiên mới.";
      } else if (_timerService.workSeconds >= _timerService.maxWorkSeconds) {
        return "👀 Đang nghỉ ngơi tích cực: ${_timerService.awaySeconds}s / 20s";
      } else {
        return "😌 Bạn đang không nhìn màn hình (Thư giãn)";
      }
    }
  }

  Widget _buildMetricMiniGauge(String label, double value, double threshold) {
    final bool isExceeded = value.abs() >= threshold;
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.white54)),
        const SizedBox(height: 4),
        Container(
          width: 80,
          height: 8,
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Stack(
            children: [
              Align(
                alignment: Alignment(value.clamp(-1.0, 1.0), 0.0),
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: isExceeded ? Colors.redAccent : Colors.tealAccent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                left: 40 - (40 * threshold),
                top: 0,
                bottom: 0,
                child: Container(width: 1, color: Colors.white24),
              ),
              Positioned(
                right: 40 - (40 * threshold),
                top: 0,
                bottom: 0,
                child: Container(width: 1, color: Colors.white24),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value.toStringAsFixed(2),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isExceeded ? Colors.redAccent : Colors.greenAccent,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_timerService, _eyeTrackingService]),
      builder: (context, _) {
        final bool isWarning = _timerService.workSeconds >= _timerService.maxWorkSeconds;

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E1B4B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ================= LEFT PANEL: CAMERA & LIVE METRICS =================
                    Expanded(
                      flex: 11,
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isWarning 
                                      ? Colors.redAccent.withOpacity(0.8) 
                                      : (_eyeTrackingService.isLookingAtScreen 
                                          ? const Color(0xFF0D9488).withOpacity(0.8) 
                                          : Colors.amberAccent.withOpacity(0.8)),
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: isWarning 
                                        ? Colors.redAccent.withOpacity(0.2) 
                                        : (_eyeTrackingService.isLookingAtScreen 
                                            ? const Color(0xFF0D9488).withOpacity(0.2) 
                                            : Colors.amberAccent.withOpacity(0.2)),
                                    blurRadius: 15,
                                    spreadRadius: 2,
                                  )
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(17),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    _eyeTrackingService.cameraReady && _eyeTrackingService.controller != null && _eyeTrackingService.controller!.value.isInitialized
                                        ? AspectRatio(
                                            aspectRatio: _eyeTrackingService.controller!.value.aspectRatio,
                                            child: CameraPreview(_eyeTrackingService.controller!),
                                          )
                                        : Container(
                                            color: Colors.black87,
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                const CircularProgressIndicator(color: Color(0xFF0D9488)),
                                                const SizedBox(height: 16),
                                                Text(_eyeTrackingService.statusMessage, style: const TextStyle(color: Colors.white70)),
                                              ],
                                            ),
                                          ),
                                    Positioned(
                                      top: 16,
                                      left: 16,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(color: Colors.white10),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: _eyeTrackingService.isLookingAtScreen ? Colors.green : Colors.orange,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              _eyeTrackingService.isLookingAtScreen ? "Đang nhìn thẳng" : "Không nhìn màn hình",
                                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.04),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white.withOpacity(0.08)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.analytics_outlined, color: Color(0xFF14B8A6), size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      "Thông số Trực quan (Real-time Offsets)",
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        _buildMetricMiniGauge("Đầu: Xoay(Yaw)", _eyeTrackingService.yawOffset, _eyeTrackingService.yawThreshold),
                                        _buildMetricMiniGauge("Đầu: Gật(Pitch)", _eyeTrackingService.pitchOffset, _eyeTrackingService.pitchThreshold),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        _buildMetricMiniGauge("Mắt T. (H)", _eyeTrackingService.leftH, _eyeTrackingService.hGazeThreshold),
                                        _buildMetricMiniGauge("Mắt T. (V)", _eyeTrackingService.leftV, _eyeTrackingService.vGazeThreshold),
                                        _buildMetricMiniGauge("Mắt P. (H)", _eyeTrackingService.rightH, _eyeTrackingService.hGazeThreshold),
                                        _buildMetricMiniGauge("Mắt P. (V)", _eyeTrackingService.rightV, _eyeTrackingService.vGazeThreshold),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _eyeTrackingService.gazeInfo,
                                  style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11, fontFeatures: const [FontFeature.tabularFigures()]),
                                  textAlign: TextAlign.start,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),

                    // ================= RIGHT PANEL: DASHBOARD CONTROLS =================
                    Expanded(
                      flex: 9,
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.shield_outlined, color: Color(0xFF14B8A6), size: 28),
                                    SizedBox(width: 10),
                                    Text(
                                      "PROTECT EYES AI",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.2,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red.withOpacity(0.1),
                                    foregroundColor: Colors.redAccent,
                                    elevation: 0,
                                    side: BorderSide(color: Colors.redAccent.withOpacity(0.3)),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  ),
                                  icon: const Icon(Icons.power_settings_new, size: 18),
                                  label: const Text("Thoát", style: TextStyle(fontWeight: FontWeight.bold)),
                                  onPressed: () async {
                                    _timerService.dispose();
                                    _eyeTrackingService.dispose();
                                    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
                                      await windowManager.destroy();
                                    } else {
                                      exit(0);
                                    }
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            TimerCard(
                              workSeconds: _timerService.workSeconds,
                              maxWorkSeconds: _timerService.maxWorkSeconds,
                              statusMessage: _currentStatusMessage,
                              onReset: _timerService.resetSession,
                            ),
                            const SizedBox(height: 16),
                            StatsCard(
                              totalSuccessfulRests: _timerService.totalSuccessfulRests,
                              totalWarningTriggered: _timerService.totalWarningTriggered,
                            ),
                            const SizedBox(height: 16),
                            SettingsCard(
                              sensitivity: _eyeTrackingService.sensitivity,
                              useTestTime: _timerService.useTestTime,
                              soundEnabled: _timerService.soundEnabled,
                              onSensitivityChanged: _eyeTrackingService.setSensitivity,
                              onTestTimeChanged: _timerService.setTestMode,
                              onSoundEnabledChanged: _timerService.setSoundEnabled,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
