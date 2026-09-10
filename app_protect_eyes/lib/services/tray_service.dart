import 'package:flutter/foundation.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

class TrayService with TrayListener {
  Future<void> init() async {
    try {
      await trayManager.setIcon('assets/eye-protection.ico');
    } catch (e) {
      debugPrint('Tray icon not found or failed to load: $e');
    }

    try {
      await trayManager.setToolTip('Protect Eyes AI');
    } catch (e) {
      debugPrint('Failed to set tray tooltip: $e');
    }

    try {
      Menu menu = Menu(
        items: [
          MenuItem(
            key: 'restore',
            label: 'Hiển thị ứng dụng',
          ),
          MenuItem.separator(),
          MenuItem(
            key: 'exit',
            label: 'Thoát hoàn toàn',
          ),
        ],
      );
      await trayManager.setContextMenu(menu);
    } catch (e) {
      debugPrint('Failed to set tray context menu: $e');
    }

    trayManager.addListener(this);
  }

  @override
  void onTrayIconMouseDown() {
    // Đảm bảo show() hoàn thành trước khi focus() được gọi
    windowManager.show().then((_) => windowManager.focus());
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    // Dùng .then() thay vì async override — framework không await Future từ void override
    if (menuItem.key == 'restore') {
      windowManager.show().then((_) => windowManager.focus());
    } else if (menuItem.key == 'exit') {
      windowManager.setPreventClose(false)
          .then((_) => windowManager.close());
    }
  }

  void dispose() {
    trayManager.removeListener(this);
  }
}
