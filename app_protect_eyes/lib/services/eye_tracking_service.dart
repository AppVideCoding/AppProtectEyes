import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:face_detection_tflite/face_detection_tflite.dart' as tflite;

class EyeTrackingService extends ChangeNotifier {
  CameraController? controller;
  tflite.FaceDetector? faceDetector;

  bool isDetecting = false;
  bool cameraReady = false;
  bool aiReady = false;
  
  String statusMessage = "Đang khởi động...";
  String gazeInfo = "";
  
  bool isLookingAtScreen = false;
  
  double yawOffset = 0.0;
  double pitchOffset = 0.0;
  double leftH = 0.0;
  double leftV = 0.0;
  double rightH = 0.0;
  double rightV = 0.0;
  
  String sensitivity = "Normal";
  
  Timer? _detectionTimer;

  // Cấu hình threshold
  double get hGazeThreshold {
    if (sensitivity == "Strict") return 0.15; 
    if (sensitivity == "Relaxed") return 0.30; 
    return 0.20; 
  }

  double get vGazeThreshold {
    if (sensitivity == "Strict") return 0.08; 
    if (sensitivity == "Relaxed") return 0.20;
    return 0.12; 
  }

  double get yawThreshold {
    if (sensitivity == "Strict") return 0.15;
    if (sensitivity == "Relaxed") return 0.30;
    return 0.20;
  }

  double get pitchThreshold {
    if (sensitivity == "Strict") return 0.15;
    if (sensitivity == "Relaxed") return 0.30;
    return 0.20;
  }

  void setSensitivity(String value) {
    sensitivity = value;
    notifyListeners();
  }

  Future<void> initAll(List<CameraDescription> cameras, VoidCallback onReady) async {
    statusMessage = "Đang tải mô hình AI...";
    notifyListeners();

    try {
      faceDetector = await tflite.FaceDetector.create(
        model: tflite.FaceDetectionModel.full,
      );
      aiReady = true;
      statusMessage = "AI sẵn sàng. Đang mở Camera...";
      notifyListeners();
    } catch (e) {
      developer.log("Lỗi khởi tạo AI: $e", name: 'EyeTrackingService');
      statusMessage = "Lỗi tải AI: $e";
      notifyListeners();
      return;
    }

    if (cameras.isEmpty) {
      statusMessage = "Không tìm thấy Camera!";
      notifyListeners();
      return;
    }

    controller = CameraController(
      cameras[0],
      ResolutionPreset.low,
      enableAudio: false,
    );

    try {
      await controller!.initialize();
      cameraReady = true;
      statusMessage = "Sẵn sàng! Đang chờ camera ổn định...";
      notifyListeners();
    } catch (e) {
      statusMessage = "Lỗi mở camera: $e";
      notifyListeners();
      return;
    }

    await Future.delayed(const Duration(seconds: 2));

    if (cameraReady && aiReady) {
      statusMessage = "✅ Đang bảo vệ mắt...";
      onReady();
      notifyListeners();
    }
  }

  void startDetectionLoop(Function(bool) onDetectionResult) {
    _detectionTimer?.cancel();
    _detectionTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (isDetecting) return;
      if (controller == null || !controller!.value.isInitialized) return;
      _captureAndDetect(onDetectionResult);
    });
  }

  Future<void> _captureAndDetect(Function(bool) onDetectionResult) async {
    isDetecting = true;
    String? filePath;
    try {
      XFile file = await controller!.takePicture();
      filePath = file.path;

      List<tflite.Face> faces = await faceDetector!.detectFacesFromFilepath(filePath);

      if (faces.isNotEmpty) {
        tflite.Face face = faces.first;
        isLookingAtScreen = _isGazingAtScreen(face);
        onDetectionResult(isLookingAtScreen);
      } else {
        isLookingAtScreen = false;
        yawOffset = 0.0;
        pitchOffset = 0.0;
        leftH = 0.0; leftV = 0.0;
        rightH = 0.0; rightV = 0.0;
        gazeInfo = "Không tìm thấy khuôn mặt trong camera";
        onDetectionResult(false);
      }
      notifyListeners();
    } catch (e) {
      developer.log("Detection error: $e", name: 'EyeTrackingService');
    } finally {
      if (filePath != null) {
        try { await File(filePath).delete(); } catch (_) {}
      }
      isDetecting = false;
    }
  }

  Map<String, double> _getEyeGazeOffsets(tflite.Eye eye) {
    final iris = eye.irisCenter;
    final mesh = eye.mesh;

    if (mesh.length < 15) {
      final contour = eye.irisContour;
      if (contour.isEmpty) return {"hOffset": 0.0, "vOffset": 0.0};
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
      if (maxExtent == 0) return {"hOffset": 0.0, "vOffset": 0.0};
      return {
        "hOffset": dx / maxExtent,
        "vOffset": dy / maxExtent,
      };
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
    if (eyeWidth == 0 || eyeHeight == 0) return {"hOffset": 0.0, "vOffset": 0.0};

    double hRatio = (iris.x - eyeMinX) / eyeWidth;
    double vRatio = (iris.y - eyeMinY) / eyeHeight;

    return {
      "hOffset": hRatio - 0.5,
      "vOffset": vRatio - 0.5,
    };
  }

  Map<String, double> _getHeadPoseOffsets(tflite.Face face) {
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
      return {"yawOffset": 0.0, "pitchOffset": 0.0, "rollOffset": 0.0};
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
        calculatedPitchOffset = pitchRatio - 0.4;
      }
    } else {
      double eyeWidth = (rightEyeX - leftEyeX).abs();
      if (eyeWidth > 0) {
        double ratio = (noseY - eyeMidY) / eyeWidth;
        calculatedPitchOffset = ratio - 0.35;
      }
    }

    double dx = rightEyeX - leftEyeX;
    double dy = rightEyeY - leftEyeY;
    double rollOffset = dx != 0 ? dy / dx : 0.0;

    return {
      "yawOffset": calculatedYawOffset,
      "pitchOffset": calculatedPitchOffset,
      "rollOffset": rollOffset,
    };
  }

  bool _isGazingAtScreen(tflite.Face face) {
    try {
      final headPose = _getHeadPoseOffsets(face);
      double yaw = headPose["yawOffset"]!;
      double pitch = headPose["pitchOffset"]!;
      double roll = headPose["rollOffset"]!;

      yawOffset = yaw;
      pitchOffset = pitch;

      double lh = 0.0, lv = 0.0;
      double rh = 0.0, rv = 0.0;

      final eyePair = face.eyes;
      if (eyePair != null) {
        if (eyePair.leftEye != null) {
          final offsets = _getEyeGazeOffsets(eyePair.leftEye!);
          lh = offsets["hOffset"]!;
          lv = offsets["vOffset"]!;
        }
        if (eyePair.rightEye != null) {
          final offsets = _getEyeGazeOffsets(eyePair.rightEye!);
          rh = offsets["hOffset"]!;
          rv = offsets["vOffset"]!;
        }
      }

      leftH = lh;
      leftV = lv;
      rightH = rh;
      rightV = rv;

      double avgEyeH = (lh + rh) / 2;
      double avgEyeV = (lv + rv) / 2;

      const double kYawWeight = 0.85;
      const double kPitchWeight = 0.80;

      double netH = yaw + avgEyeH * kYawWeight;
      double netV = pitch + avgEyeV * kPitchWeight;
      
      const double baselineScreenV = 0.30;
      const double baselineScreenH = 0.05;

      bool gazeOk = (netH - baselineScreenH).abs() < hGazeThreshold && (netV - baselineScreenV).abs() < vGazeThreshold;
      bool headPoseOk = yaw.abs() < 0.40 && pitch.abs() < 0.40 && roll.abs() < 0.40;

      bool totalOk = gazeOk && headPoseOk;

      gazeInfo = "Bù trừ Ngang: ${netH.toStringAsFixed(2)} (Đầu: ${yaw.toStringAsFixed(2)} + Mắt: ${avgEyeH.toStringAsFixed(2)})\n"
                  "Bù trừ Dọc: ${netV.toStringAsFixed(2)} (Đầu: ${pitch.toStringAsFixed(2)} + Mắt: ${avgEyeV.toStringAsFixed(2)})\n"
                  "Trạng thái: ${totalOk ? '✅ Đang nhìn màn hình' : '❌ Đang nhìn chỗ khác'}";

      return totalOk;
    } catch (e) {
      developer.log("Gaze error: $e", name: 'EyeTrackingService');
      gazeInfo = "Lỗi phân tích hướng nhìn: $e";
      return true; // Fallback an toàn
    }
  }

  void stop() {
    _detectionTimer?.cancel();
  }

  @override
  void dispose() {
    stop();
    controller?.dispose();
    faceDetector?.dispose();
    super.dispose();
  }
}
