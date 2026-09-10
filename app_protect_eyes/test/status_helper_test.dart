import 'package:flutter_test/flutter_test.dart';
import 'package:app_protect_eyes/services/status_helper.dart';

void main() {
  group('EyeProtectionStatusHelper Tests', () {
    test('Returns cameraStatusMessage when camera or AI is not ready', () {
      final msg = EyeProtectionStatusHelper.calculateStatusMessage(
        cameraReady: false,
        aiReady: false,
        cameraStatusMessage: 'Đang tải mô hình AI...',
        gazeInfo: '',
        isLookingAtScreen: false,
        workSeconds: 0,
        maxWorkSeconds: 1200,
        awaySeconds: 0,
      );

      expect(msg, equals('Đang tải mô hình AI...'));
    });

    test('Returns rest completed message when work time reached and awaySeconds >= 20', () {
      final msg = EyeProtectionStatusHelper.calculateStatusMessage(
        cameraReady: true,
        aiReady: true,
        cameraStatusMessage: 'Sẵn sàng',
        gazeInfo: 'Looking away',
        isLookingAtScreen: false,
        workSeconds: 1200,
        maxWorkSeconds: 1200,
        awaySeconds: 20,
      );

      expect(msg, equals('🎉 Hoàn thành nghỉ ngơi! Bắt đầu phiên mới.'));
    });

    test('Returns look away warning when looking at screen and workSeconds >= maxWorkSeconds', () {
      final msg = EyeProtectionStatusHelper.calculateStatusMessage(
        cameraReady: true,
        aiReady: true,
        cameraStatusMessage: 'Sẵn sàng',
        gazeInfo: 'Looking',
        isLookingAtScreen: true,
        workSeconds: 1200,
        maxWorkSeconds: 1200,
        awaySeconds: 0,
      );

      expect(msg, equals('⚠️ Nhìn đi chỗ khác 20 giây để bảo vệ mắt!'));
    });

    test('Returns focusing message when looking at screen during work session', () {
      final msg = EyeProtectionStatusHelper.calculateStatusMessage(
        cameraReady: true,
        aiReady: true,
        cameraStatusMessage: 'Sẵn sàng',
        gazeInfo: 'Looking',
        isLookingAtScreen: true,
        workSeconds: 300,
        maxWorkSeconds: 1200,
        awaySeconds: 0,
      );

      expect(msg, equals('👁️ Bạn đang tập trung nhìn màn hình'));
    });
  });
}
