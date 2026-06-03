import 'dart:io';
import 'package:flutter/material.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

class TrayService with TrayListener {
  Future<void> init() async {
    await trayManager.setIcon('assets/eye-protection.ico');
    await trayManager.setToolTip('Protect Eyes AI');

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
    trayManager.addListener(this);
  }

  @override
  void onTrayIconMouseDown() {
    windowManager.show();
    windowManager.focus();
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    if (menuItem.key == 'restore') {
      windowManager.show();
      windowManager.focus();
    } else if (menuItem.key == 'exit') {
      windowManager.destroy();
      exit(0);
    }
  }

  void dispose() {
    trayManager.removeListener(this);
  }
}
