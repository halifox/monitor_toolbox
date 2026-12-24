#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>

#include <memory>

#include "win32_window.h"

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project, bool cli = false);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  bool FinishDisplayMode(bool keep);
  std::function<bool(bool)> finish_layout_;
  std::wstring pending_display_;
  DEVMODEW previous_mode_{};
  DEVMODEW pending_mode_{};
  UINT taskbar_created_ = 0;
  bool tray_added_ = false;
  bool hotkeys_registered_ = false;
  HDEVNOTIFY monitor_notifications_ = nullptr;
  bool StartScreenTest(HMONITOR monitor);
  void EndScreenTest();
  bool FitScreenTest();
  void NotifyScreenTestEnded();
  bool screen_test_active_ = false;
  HMONITOR screen_test_monitor_ = nullptr;
  LONG_PTR window_style_ = 0;
  WINDOWPLACEMENT window_placement_{};

  // The project to run.
  flutter::DartProject project_;
  bool cli_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
