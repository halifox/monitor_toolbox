#include "flutter_window.h"

#include <optional>

#include "flutter/generated_plugin_registrant.h"

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

namespace {
constexpr wchar_t kOverlayClass[] = L"MonitorToolboxIdentity";

LRESULT CALLBACK OverlayProc(HWND hwnd, UINT message, WPARAM wp, LPARAM lp) {
  if (message == WM_TIMER) {
    DestroyWindow(hwnd);
    return 0;
  }
  if (message == WM_PAINT) {
    PAINTSTRUCT paint{};
    HDC dc = BeginPaint(hwnd, &paint);
    RECT rect{};
    GetClientRect(hwnd, &rect);
    FillRect(dc, &rect, GetSysColorBrush(COLOR_INFOTEXT));
    SetTextColor(dc, GetSysColor(COLOR_INFOBK));
    SetBkMode(dc, TRANSPARENT);
    HFONT font = CreateFontW(-44, 0, 0, 0, FW_SEMIBOLD, FALSE, FALSE, FALSE,
                             DEFAULT_CHARSET, OUT_DEFAULT_PRECIS,
                             CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY,
                             DEFAULT_PITCH, L"Segoe UI");
    auto old = SelectObject(dc, font);
    wchar_t label[256]{};
    GetWindowTextW(hwnd, label, 256);
    DrawTextW(dc, label, -1, &rect, DT_CENTER | DT_VCENTER | DT_SINGLELINE |
                                        DT_NOPREFIX | DT_END_ELLIPSIS);
    SelectObject(dc, old);
    DeleteObject(font);
    EndPaint(hwnd, &paint);
    return 0;
  }
  return DefWindowProcW(hwnd, message, wp, lp);
}

// Use the selected logical display, not the primary adapter or EDID preference.
flutter::EncodableValue CurrentMode(const flutter::EncodableValue* argument) {
  if (!argument) return {};
  const auto handle = argument->TryGetLongValue();
  if (!handle) return {};
  MONITORINFOEXW info{};
  info.cbSize = sizeof(info);
  DEVMODEW mode{};
  mode.dmSize = static_cast<WORD>(sizeof(mode));
  if (!GetMonitorInfoW(reinterpret_cast<HMONITOR>(*handle), &info) ||
      !EnumDisplaySettingsW(info.szDevice, ENUM_CURRENT_SETTINGS, &mode)) {
    return {};
  }
  return flutter::EncodableValue(flutter::EncodableList{
      flutter::EncodableValue(static_cast<int32_t>(mode.dmPelsWidth)),
      flutter::EncodableValue(static_cast<int32_t>(mode.dmPelsHeight)),
      flutter::EncodableValue(static_cast<int32_t>(mode.dmDisplayFrequency))});
}

bool Identify(const flutter::EncodableValue* arguments) {
  const auto* args = std::get_if<flutter::EncodableList>(arguments);
  if (!args || args->size() != 2) return false;
  const auto handle = args->at(0).TryGetLongValue();
  const auto* text = std::get_if<std::string>(&args->at(1));
  if (!handle || !text) return false;

  MONITORINFO info{};
  info.cbSize = sizeof(info);
  if (!GetMonitorInfoW(reinterpret_cast<HMONITOR>(*handle), &info)) return false;
  wchar_t label[256]{};
  if (!MultiByteToWideChar(CP_UTF8, 0, text->c_str(), -1, label, 256)) {
    return false;
  }
  WNDCLASSW wc{};
  wc.lpfnWndProc = OverlayProc;
  wc.hInstance = GetModuleHandleW(nullptr);
  wc.lpszClassName = kOverlayClass;
  if (!RegisterClassW(&wc) && GetLastError() != ERROR_CLASS_ALREADY_EXISTS) {
    return false;
  }
  const RECT& r = info.rcMonitor;
  const HWND overlay = CreateWindowExW(
      WS_EX_TOPMOST | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE, kOverlayClass,
      label, WS_POPUP, (r.left + r.right) / 2 - 260,
      (r.top + r.bottom) / 2 - 60, 520, 120, nullptr, nullptr, wc.hInstance,
      nullptr);
  if (!overlay) return false;
  if (!SetTimer(overlay, 1, 2400, nullptr)) {
    DestroyWindow(overlay);
    return false;
  }
  ShowWindow(overlay, SW_SHOWNOACTIVATE);
  return true;
}
}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  flutter::MethodChannel<flutter::EncodableValue> identity(
      flutter_controller_->engine()->messenger(), "monitor_toolbox/identity",
      &flutter::StandardMethodCodec::GetInstance());
  identity.SetMethodCallHandler([](const auto& call, auto result) {
    if (call.method_name() == "version") {
      result->Success(flutter::EncodableValue(std::string(FLUTTER_VERSION)));
    } else if (call.method_name() != "identify") {
      result->NotImplemented();
    } else if (Identify(call.arguments())) {
      result->Success();
    } else {
      result->Error("identify", "Could not identify this logical display");
    }
  });
  flutter::MethodChannel<flutter::EncodableValue> mode(
      flutter_controller_->engine()->messenger(), "monitor_toolbox/display_mode",
      &flutter::StandardMethodCodec::GetInstance());
  mode.SetMethodCallHandler([](const auto& call, auto result) {
    if (call.method_name() == "current") {
      result->Success(CurrentMode(call.arguments()));
    } else {
      result->NotImplemented();
    }
  });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (message == WM_DISPLAYCHANGE && flutter_controller_) {
    flutter::MethodChannel<flutter::EncodableValue> displays(
        flutter_controller_->engine()->messenger(), "monitor_toolbox/displays",
        &flutter::StandardMethodCodec::GetInstance());
    displays.InvokeMethod("changed", nullptr);
  }
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
