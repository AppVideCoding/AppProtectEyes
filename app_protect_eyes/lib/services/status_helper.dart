class EyeProtectionStatusHelper {
  /// Hàm thuần túy (Pure Function) tính toán thông điệp trạng thái dựa trên dữ liệu đầu vào.
  /// Rất dễ viết Unit Test độc lập mà không cần khởi tạo Flutter UI hay Widget State.
  static String calculateStatusMessage({
    required bool cameraReady,
    required bool aiReady,
    required String cameraStatusMessage,
    required String gazeInfo,
    required bool isLookingAtScreen,
    required int workSeconds,
    required int maxWorkSeconds,
    required int awaySeconds,
  }) {
    if (!cameraReady || !aiReady) {
      return cameraStatusMessage;
    }

    if (gazeInfo.contains("Không tìm thấy khuôn mặt trong camera")) {
      if (workSeconds >= maxWorkSeconds && awaySeconds >= 20) {
        return "🎉 Hoàn thành nghỉ ngơi! Bắt đầu phiên mới.";
      } else if (workSeconds >= maxWorkSeconds) {
        return "👀 Đang nghỉ ngơi tích cực: ${awaySeconds}s / 20s";
      } else {
        return "😌 Đang nghỉ ngơi (Không thấy khuôn mặt)";
      }
    }

    if (isLookingAtScreen) {
      if (workSeconds >= maxWorkSeconds) {
        return "⚠️ Nhìn đi chỗ khác 20 giây để bảo vệ mắt!";
      } else {
        return "👁️ Bạn đang tập trung nhìn màn hình";
      }
    } else {
      if (workSeconds >= maxWorkSeconds && awaySeconds >= 20) {
        return "🎉 Hoàn thành nghỉ ngơi! Bắt đầu phiên mới.";
      } else if (workSeconds >= maxWorkSeconds) {
        return "👀 Đang nghỉ ngơi tích cực: ${awaySeconds}s / 20s";
      } else {
        return "😌 Bạn đang không nhìn màn hình (Thư giãn)";
      }
    }
  }
}
