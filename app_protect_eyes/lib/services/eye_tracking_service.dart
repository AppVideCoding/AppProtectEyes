import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:face_detection_tflite/face_detection_tflite.dart' as tflite;

// Enum type-safe thay vì raw String cho cấu hình độ nhạy cảm
enum GazeSensitivity { strict, normal, relaxed }

// Record typedefs cho kiểu trả về type-safe, thay thế Map<String, double>
typedef _GazeOffset = ({double hOffset, double vOffset});
typedef _HeadPoseOffset = ({double yawOffset, double pitchOffset});

class EyeTrackingService extends ChangeNotifier {
  CameraController? _controller;
  CameraController? get controller => _controller;

  tflite.FaceDetector? _faceDetector;
  tflite.FaceDetector? get faceDetector => _faceDetector;

  bool _isDetecting = false;
  bool get isDetecting => _isDetecting;

  bool _cameraReady = false;
  bool get cameraReady => _cameraReady;

  bool _aiReady = false;
  bool get aiReady => _aiReady;

  String _statusMessage = "Đang khởi động...";
  String get statusMessage => _statusMessage;

  String _gazeInfo = "";
  String get gazeInfo => _gazeInfo;

  bool _isLookingAtScreen = false;
  bool get isLookingAtScreen => _isLookingAtScreen;

  double _yawOffset = 0.0;
  double get yawOffset => _yawOffset;

  double _pitchOffset = 0.0;
  double get pitchOffset => _pitchOffset;

  double _leftH = 0.0;
  double get leftH => _leftH;

  double _leftV = 0.0;
  double get leftV => _leftV;

  double _rightH = 0.0;
  double get rightH => _rightH;

  double _rightV = 0.0;
  double get rightV => _rightV;

  GazeSensitivity _sensitivity = GazeSensitivity.normal;
  GazeSensitivity get sensitivity => _sensitivity;

  bool _isDisposed = false;

  Timer? _detectionTimer;

  // Named constants cho gaze algorithm — tránh magic numbers
  static const double _kYawWeight = 0.85;
  static const double _kPitchWeight = 0.80;
  static const double _kBaselineScreenV = 0.30;
  static const double _kBaselineScreenH = 0.05;
  static const double _kMaxHeadYaw = 0.40;
  static const double _kMaxHeadPitch = 0.40;
  static const double _kPitchNeutralRatio = 0.40;
  static const double _kPitchEyeWidthRatio = 0.35;

  // Cấu hình threshold dùng switch expression — exhaustive, type-safe, không cần default
  double get hGazeThreshold => switch (_sensitivity) {
    GazeSensitivity.strict  => 0.15,
    GazeSensitivity.normal  => 0.20,
    GazeSensitivity.relaxed => 0.30,
  };

  double get vGazeThreshold => switch (_sensitivity) {
    GazeSensitivity.strict  => 0.08,
    GazeSensitivity.normal  => 0.12,
    GazeSensitivity.relaxed => 0.20,
  };

  double get yawThreshold => switch (_sensitivity) {
    GazeSensitivity.strict  => 0.15,
    GazeSensitivity.normal  => 0.20,
    GazeSensitivity.relaxed => 0.30,
  };

  double get pitchThreshold => switch (_sensitivity) {
    GazeSensitivity.strict  => 0.15,
    GazeSensitivity.normal  => 0.20,
    GazeSensitivity.relaxed => 0.30,
  };

  void setSensitivity(GazeSensitivity value) {
    _sensitivity = value;
    notifyListeners();
  }

  Future<void> initAll(List<CameraDescription> cameras, VoidCallback onReady) async {
    _statusMessage = "Đang tải mô hình AI...";
    notifyListeners();

    try {
      _faceDetector = await tflite.FaceDetector.create(
        model: tflite.FaceDetectionModel.full,
      );
    } catch (e) {
      developer.log("Lỗi khởi tạo AI: $e", name: 'EyeTrackingService');
      if (_isDisposed) return;
      _statusMessage = "Lỗi tải AI: $e";
      notifyListeners();
      return;
    }
    if (_isDisposed) return;  // guard sau await khởi tạo AI
    _aiReady = true;
    _statusMessage = "AI sẵn sàng. Đang mở Camera...";
    notifyListeners();

    if (cameras.isEmpty) {
      _statusMessage = "Không tìm thấy Camera!";
      notifyListeners();
      return;
    }

    _controller = CameraController(
      cameras[0],
      ResolutionPreset.low,
      enableAudio: false,
    );

    try {
      await _controller!.initialize();
    } catch (e) {
      await _controller?.dispose();
      _controller = null;
      await _faceDetector?.dispose();
      _faceDetector = null;
      _aiReady = false;
      if (_isDisposed) return;
      _statusMessage = "Lỗi mở camera: $e";
      notifyListeners();
      return;
    }
    if (_isDisposed) return;  // guard sau await khởi tạo camera
    _cameraReady = true;
    _statusMessage = "Sẵn sàng! Đang chờ camera ổn định...";
    notifyListeners();

    await Future.delayed(const Duration(seconds: 2));
    if (_isDisposed) return;  // guard sau delay 2 giây

    if (_cameraReady && _aiReady) {
      _statusMessage = "✅ Đang bảo vệ mắt...";
      onReady();
      notifyListeners();
    }
  }

  void startDetectionLoop(Function(bool) onDetectionResult) {
    _detectionTimer?.cancel();
    _detectionTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_isDetecting) return;
      if (_controller == null || !_controller!.value.isInitialized) return;
      _captureAndDetect(onDetectionResult);
    });
  }

  Future<void> _captureAndDetect(Function(bool) onDetectionResult) async {
    if (_isDisposed) return;
    final localController = _controller;
    final localDetector = _faceDetector;  // capture local để tránh null sau async gap
    if (localController == null || !localController.value.isInitialized) return;
    if (localDetector == null) return;
    _isDetecting = true;
    String? filePath;
    try {
      XFile file = await localController.takePicture();
      filePath = file.path;
      if (_isDisposed) return;  // guard sau await takePicture

      List<tflite.Face> faces = await localDetector.detectFacesFromFilepath(filePath);
      if (_isDisposed) return;  // guard sau await detectFaces

      if (faces.isNotEmpty) {
        tflite.Face face = faces.first;
        _isLookingAtScreen = _isGazingAtScreen(face);
        onDetectionResult(_isLookingAtScreen);
      } else {
        _isLookingAtScreen = false;
        _yawOffset = 0.0;
        _pitchOffset = 0.0;
        _leftH = 0.0; _leftV = 0.0;
        _rightH = 0.0; _rightV = 0.0;
        _gazeInfo = "Không tìm thấy khuôn mặt trong camera";
        onDetectionResult(false);
      }
      notifyListeners();
    } catch (e) {
      developer.log("Detection error: $e", name: 'EyeTrackingService');
    } finally {
      if (filePath != null) {
        try { await File(filePath).delete(); } catch (_) {}
      }
      _isDetecting = false;
    }
  }

  // Trả về _GazeOffset record thay vì Map<String, double> — type-safe, không rủi ro null
  _GazeOffset _getEyeGazeOffsets(tflite.Eye eye) {
    final iris = eye.irisCenter;
    final mesh = eye.mesh;

    if (mesh.length < 15) {
      final contour = eye.irisContour;
      if (contour.isEmpty) return (hOffset: 0.0, vOffset: 0.0);
      double cx = 0, cy = 0;
      for (final p in contour) { cx += p.x; cy += p.y; }
      cx /= contour.length; cy /= contour.length;

      double dx = iris.x - cx;
      double dy = iris.y - cy;
      double maxExtent = 0;
      for (final p in contour) {
        double d = sqrt(pow(p.x - cx, 2) + pow(p.y - cy, 2));
        if (d > maxExtent) maxExtent = d;
      }
      if (maxExtent == 0) return (hOffset: 0.0, vOffset: 0.0);
      return (hOffset: dx / maxExtent, vOffset: dy / maxExtent);
    }

    double eyeMinX = double.infinity, eyeMaxX = double.negativeInfinity;
    double eyeMinY = double.infinity, eyeMaxY = double.negativeInfinity;
    for (final p in mesh) {
      if (p.x < eyeMinX) eyeMinX = p.x;
      if (p.x > eyeMaxX) eyeMaxX = p.x;
      if (p.y < eyeMinY) eyeMinY = p.y;
      if (p.y > eyeMaxY) eyeMaxY = p.y;
    }

    double eyeWidth = eyeMaxX - eyeMinX;
    double eyeHeight = eyeMaxY - eyeMinY;
    if (eyeWidth == 0 || eyeHeight == 0) return (hOffset: 0.0, vOffset: 0.0);

    double hRatio = (iris.x - eyeMinX) / eyeWidth;
    double vRatio = (iris.y - eyeMinY) / eyeHeight;

    return (hOffset: hRatio - 0.5, vOffset: vRatio - 0.5);
  }

  // Trả về _HeadPoseOffset record, đã bỏ rollOffset vì không được dùng đến
  _HeadPoseOffset _getHeadPoseOffsets(tflite.Face face) {
    double? leftEyeX, rightEyeX, leftEyeY, rightEyeY, noseX, noseY, mouthY;

    final faceMesh = face.mesh;
    if (faceMesh != null && faceMesh.length >= 468) {
      noseX = faceMesh[1].x;
      noseY = faceMesh[1].y;
      leftEyeX = faceMesh[133].x;
      leftEyeY = faceMesh[133].y;
      rightEyeX = faceMesh[362].x;
      rightEyeY = faceMesh[362].y;
      mouthY = faceMesh[0].y;
    } else {
      final lm = face.landmarks;
      if (lm.leftEye != null && lm.rightEye != null && lm.noseTip != null) {
        leftEyeX = lm.leftEye!.x;
        leftEyeY = lm.leftEye!.y;
        rightEyeX = lm.rightEye!.x;
        rightEyeY = lm.rightEye!.y;
        noseX = lm.noseTip!.x;
        noseY = lm.noseTip!.y;
        if (lm.mouth != null) {
          mouthY = lm.mouth!.y;
        }
      }
    }

    if (leftEyeX == null || rightEyeX == null || noseX == null || noseY == null) {
      return (yawOffset: 0.0, pitchOffset: 0.0);
    }

    double dLeft = (noseX - leftEyeX).abs();
    double dRight = (noseX - rightEyeX).abs();
    double yawRatio = dLeft / (dLeft + dRight);
    double calculatedYawOffset = yawRatio - 0.5;

    double calculatedPitchOffset = 0.0;
    double eyeMidY = (leftEyeY! + rightEyeY!) / 2;
    if (mouthY != null) {
      double dEyeToNose = (noseY - eyeMidY).abs();
      double dNoseToMouth = (mouthY - noseY).abs();
      double totalDist = dEyeToNose + dNoseToMouth;
      if (totalDist > 0) {
        double pitchRatio = dEyeToNose / totalDist;
        calculatedPitchOffset = pitchRatio - _kPitchNeutralRatio;
      }
    } else {
      double eyeWidth = (rightEyeX - leftEyeX).abs();
      if (eyeWidth > 0) {
        double ratio = (noseY - eyeMidY) / eyeWidth;
        calculatedPitchOffset = ratio - _kPitchEyeWidthRatio;
      }
    }

    return (yawOffset: calculatedYawOffset, pitchOffset: calculatedPitchOffset);
  }

  bool _isGazingAtScreen(tflite.Face face) {
    try {
      final headPose = _getHeadPoseOffsets(face);
      // Truy cập record field trực tiếp — không cần null-forgiving operator (!) trên Map lookup
      double yaw = headPose.yawOffset;
      double pitch = headPose.pitchOffset;

      _yawOffset = yaw;
      _pitchOffset = pitch;

      double lh = 0.0, lv = 0.0;
      double rh = 0.0, rv = 0.0;

      final eyePair = face.eyes;
      if (eyePair != null) {
        if (eyePair.leftEye != null) {
          final offsets = _getEyeGazeOffsets(eyePair.leftEye!);
          lh = offsets.hOffset;
          lv = offsets.vOffset;
        }
        if (eyePair.rightEye != null) {
          final offsets = _getEyeGazeOffsets(eyePair.rightEye!);
          rh = offsets.hOffset;
          rv = offsets.vOffset;
        }
      }

      _leftH = lh;
      _leftV = lv;
      _rightH = rh;
      _rightV = rv;

      double avgEyeH = (lh + rh) / 2;
      double avgEyeV = (lv + rv) / 2;

      double netH = yaw + avgEyeH * _kYawWeight;
      double netV = pitch + avgEyeV * _kPitchWeight;

      bool gazeOk = (netH - _kBaselineScreenH).abs() < hGazeThreshold && (netV - _kBaselineScreenV).abs() < vGazeThreshold;
      // Trạng thái tư thế đầu chỉ kiểm tra yaw và pitch (bỏ qua roll vì nghiêng đầu trái/phải vẫn có thể nhìn màn hình tốt)
      bool headPoseOk = yaw.abs() < _kMaxHeadYaw && pitch.abs() < _kMaxHeadPitch;

      bool totalOk = gazeOk && headPoseOk;

      _gazeInfo = "Bù trừ Ngang: ${netH.toStringAsFixed(2)} (Đầu: ${yaw.toStringAsFixed(2)} + Mắt: ${avgEyeH.toStringAsFixed(2)})\n"
                  "Bù trừ Dọc: ${netV.toStringAsFixed(2)} (Đầu: ${pitch.toStringAsFixed(2)} + Mắt: ${avgEyeV.toStringAsFixed(2)})\n"
                  "Trạng thái: ${totalOk ? '✅ Đang nhìn màn hình' : '❌ Đang nhìn chỗ khác'}";

      return totalOk;
    } catch (e) {
      developer.log("Gaze error: $e", name: 'EyeTrackingService');
      _gazeInfo = "Lỗi phân tích hướng nhìn: $e";
      return false; // Fallback an toàn: mặc định không nhìn màn hình khi lỗi
    }
  }

  void stop() {
    _detectionTimer?.cancel();
  }

  @override
  void notifyListeners() {
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    stop();
    // Không await ở đây vì dispose() là void — chủ động schedule việc giải phóng tài nguyên
    _controller?.dispose().catchError((e) {
      developer.log("Error disposing camera: $e", name: 'EyeTrackingService');
    });
    _controller = null;
    _faceDetector?.dispose().catchError((e) {
      developer.log("Error disposing faceDetector: $e", name: 'EyeTrackingService');
    });
    _faceDetector = null;
    super.dispose();
  }
}
