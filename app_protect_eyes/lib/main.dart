import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:window_manager/window_manager.dart';

import 'package:local_notifier/local_notifier.dart';

import 'services/eye_tracking_service.dart';
import 'services/timer_service.dart';
import 'services/tray_service.dart';
import 'services/status_helper.dart';
import 'widgets/timer_card.dart';
import 'widgets/stats_card.dart';
import 'widgets/settings_card.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    await localNotifier.setup(
      appName: 'Protect Eyes AI',
      shortcutPolicy: ShortcutPolicy.requireCreate,
    );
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
      await windowManager.setPreventClose(true);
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

class _CameraScreenState extends State<CameraScreen> with WindowListener {
  final TimerService _timerService = TimerService();
  final EyeTrackingService _eyeTrackingService = EyeTrackingService();
  final TrayService _trayService = TrayService();

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _trayService.init();
    
    // Luôn khởi chạy bộ đếm thời gian. 
    // Nếu camera chưa sẵn sàng, giả lập là người dùng đang nhìn màn hình để bộ đếm tăng lên (phục vụ test không có camera).
    _timerService.startWorkTimer(() {
      if (!_eyeTrackingService.cameraReady) {
        return true; 
      }
      return _eyeTrackingService.isLookingAtScreen;
    });

    _eyeTrackingService.initAll(cameras, () {
      _eyeTrackingService.startDetectionLoop((isLooking) {
        // Trạng thái isLooking được cập nhật và _timerService tự động lấy mỗi giây
      });
    });
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    _trayService.dispose();
    _timerService.dispose();
    _eyeTrackingService.dispose();
    super.dispose();
  }

  @override
  void onWindowClose() {
    // Dùng .then() thay vì async/await vì WindowListener override kiểu void,
    // không đảm bảo Flutter await Future trả về từ lifecycle hook
    windowManager.isPreventClose().then((isPreventClose) {
      if (isPreventClose) windowManager.hide();
    });
  }

  String get _currentStatusMessage {
    return EyeProtectionStatusHelper.calculateStatusMessage(
      cameraReady: _eyeTrackingService.cameraReady,
      aiReady: _eyeTrackingService.aiReady,
      cameraStatusMessage: _eyeTrackingService.statusMessage,
      gazeInfo: _eyeTrackingService.gazeInfo,
      isLookingAtScreen: _eyeTrackingService.isLookingAtScreen,
      workSeconds: _timerService.workSeconds,
      maxWorkSeconds: _timerService.maxWorkSeconds,
      awaySeconds: _timerService.awaySeconds,
    );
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
                        child: ListenableBuilder(
                          listenable: Listenable.merge([_timerService, _eyeTrackingService]),
                          builder: (context, _) {
                            final bool isWarning = _timerService.workSeconds >= _timerService.maxWorkSeconds;
                            return Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isWarning 
                                      ? Colors.redAccent.withValues(alpha: 0.8) 
                                      : (_eyeTrackingService.isLookingAtScreen 
                                          ? const Color(0xFF0D9488).withValues(alpha: 0.8) 
                                          : Colors.amberAccent.withValues(alpha: 0.8)),
                                  width: 3,
                                  ),
                                boxShadow: [
                                  BoxShadow(
                                    color: isWarning 
                                        ? Colors.redAccent.withValues(alpha: 0.2) 
                                        : (_eyeTrackingService.isLookingAtScreen 
                                            ? const Color(0xFF0D9488).withValues(alpha: 0.2) 
                                            : Colors.amberAccent.withValues(alpha: 0.2)),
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
                                            padding: const EdgeInsets.all(20),
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const CircularProgressIndicator(color: Color(0xFF0D9488)),
                                                const SizedBox(height: 16),
                                                // Dùng Flexible + maxLines để tránh overflow khi error message quá dài (vd: TFLite error)
                                                Flexible(
                                                  child: Text(
                                                    _eyeTrackingService.statusMessage,
                                                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                                                    textAlign: TextAlign.center,
                                                    maxLines: 6,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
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
                            );
                          }
                        ),
                      ),
                      const SizedBox(height: 16),
                      ListenableBuilder(
                        listenable: _eyeTrackingService,
                        builder: (context, _) {
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                 const Row(
                                   children: [
                                     Icon(Icons.analytics_outlined, color: Color(0xFF14B8A6), size: 20),
                                     SizedBox(width: 8),
                                     Expanded(
                                       child: Text(
                                         "Thông số Trực quan (Real-time Offsets)",
                                         style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                                         overflow: TextOverflow.ellipsis,
                                       ),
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
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          _buildMetricMiniGauge("Mắt T. (H)", _eyeTrackingService.leftH, _eyeTrackingService.hGazeThreshold),
                                          const SizedBox(width: 8),
                                          _buildMetricMiniGauge("Mắt T. (V)", _eyeTrackingService.leftV, _eyeTrackingService.vGazeThreshold),
                                          const SizedBox(width: 8),
                                          _buildMetricMiniGauge("Mắt P. (H)", _eyeTrackingService.rightH, _eyeTrackingService.hGazeThreshold),
                                          const SizedBox(width: 8),
                                          _buildMetricMiniGauge("Mắt P. (V)", _eyeTrackingService.rightV, _eyeTrackingService.vGazeThreshold),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _eyeTrackingService.gazeInfo,
                                  style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 11, fontFeatures: const [FontFeature.tabularFigures()]),
                                  textAlign: TextAlign.start,
                                ),
                              ],
                            ),
                          );
                        }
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
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          runSpacing: 10,
                          children: [
                            const Row(
                              mainAxisSize: MainAxisSize.min,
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
                                backgroundColor: Colors.red.withValues(alpha: 0.1),
                                foregroundColor: Colors.redAccent,
                                elevation: 0,
                                side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.3)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              ),
                              icon: const Icon(Icons.arrow_downward, size: 18),
                              label: const Text("Ẩn xuống khay", style: TextStyle(fontWeight: FontWeight.bold)),
                              onPressed: () => windowManager.hide(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        ListenableBuilder(
                          listenable: Listenable.merge([_timerService, _eyeTrackingService]),
                          builder: (context, _) {
                            return TimerCard(
                              workSeconds: _timerService.workSeconds,
                              maxWorkSeconds: _timerService.maxWorkSeconds,
                              statusMessage: _currentStatusMessage,
                              onReset: _timerService.resetSession,
                            );
                          }
                        ),
                        const SizedBox(height: 16),
                        ListenableBuilder(
                          listenable: _timerService,
                          builder: (context, _) {
                            return StatsCard(
                              totalSuccessfulRests: _timerService.totalSuccessfulRests,
                              totalWarningTriggered: _timerService.totalWarningTriggered,
                            );
                          }
                        ),
                        const SizedBox(height: 16),
                        ListenableBuilder(
                          listenable: _timerService,
                          builder: (context, _) {
                            return SettingsCard(
                              useTestTime: _timerService.useTestTime,
                              soundEnabled: _timerService.soundEnabled,
                              isPlayingSound: _timerService.isPlayingSound,
                              soundOption: _timerService.soundOption,
                              customSoundName: _timerService.customSoundName,
                              onTestTimeChanged: _timerService.setTestMode,
                              onSoundEnabledChanged: _timerService.setSoundEnabled,
                              onSoundOptionChanged: _timerService.setSoundOption,
                              onPickCustomSound: _timerService.pickCustomSound,
                              onClearCustomSound: _timerService.clearCustomSound,
                              onTestSound: _timerService.playNotificationSound,
                              onStopSound: _timerService.stopSound,
                              // Background Music
                              bgMusicEnabled: _timerService.bgMusicEnabled,
                              isBgMusicPlaying: _timerService.isBgMusicPlaying,
                              bgMusicVolume: _timerService.bgMusicVolume,
                              bgMusicName: _timerService.bgMusicName,
                              onBgMusicEnabledChanged: _timerService.setBgMusicEnabled,
                              onBgMusicVolumeChanged: _timerService.setBgMusicVolume,
                              onPickBgMusic: _timerService.pickBgMusic,
                              onClearBgMusic: _timerService.clearBgMusic,
                              onToggleBgMusicPlayPause: _timerService.toggleBgMusicPlayPause,
                            );
                          }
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
  }
}
