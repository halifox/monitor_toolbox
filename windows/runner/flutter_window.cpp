#include "flutter_window.h"

#include <algorithm>
#include <optional>
#include <set>
#include <tuple>
#include <vector>
#include <shellapi.h>
#include <dbt.h>
#include <initguid.h>
#include <ntddvdeo.h>
#include "resource.h"
#include "utils.h"

#include "flutter/generated_plugin_registrant.h"

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

namespace {
constexpr UINT kTrayMessage = WM_APP + 1;
constexpr UINT_PTR kDisplayModeTimer = 17;
constexpr UINT kDisplayModeTimeout = 15000;

struct DisplayLayout {
  std::vector<DISPLAYCONFIG_PATH_INFO> paths;
  std::vector<DISPLAYCONFIG_MODE_INFO> modes;

  bool Read() {
    for (int attempt = 0; attempt < 3; ++attempt) {
      UINT32 path_count = 0, mode_count = 0;
      if (GetDisplayConfigBufferSizes(QDC_ONLY_ACTIVE_PATHS, &path_count,
                                      &mode_count) != ERROR_SUCCESS) return false;
      paths.resize(path_count);
      modes.resize(mode_count);
      const auto status = QueryDisplayConfig(QDC_ONLY_ACTIVE_PATHS, &path_count,
          paths.data(), &mode_count, modes.data(), nullptr);
      if (status == ERROR_INSUFFICIENT_BUFFER) continue;
      paths.resize(path_count);
      modes.resize(mode_count);
      return status == ERROR_SUCCESS;
    }
    return false;
  }

  bool Set(UINT32 flags) {
    return SetDisplayConfig(static_cast<UINT32>(paths.size()), paths.data(),
        static_cast<UINT32>(modes.size()), modes.data(),
        SDC_USE_SUPPLIED_DISPLAY_CONFIG | flags) == ERROR_SUCCESS;
  }
};

bool MatchesGdiDevice(const DISPLAYCONFIG_PATH_INFO& path, const wchar_t* name) {
  DISPLAYCONFIG_SOURCE_DEVICE_NAME source{};
  source.header.type = DISPLAYCONFIG_DEVICE_INFO_GET_SOURCE_NAME;
  source.header.size = sizeof(source);
  source.header.adapterId = path.sourceInfo.adapterId;
  source.header.id = path.sourceInfo.id;
  return DisplayConfigGetDeviceInfo(&source.header) == ERROR_SUCCESS &&
      wcscmp(source.viewGdiDeviceName, name) == 0;
}

std::string TargetPath(const DISPLAYCONFIG_PATH_INFO& path) {
  DISPLAYCONFIG_TARGET_DEVICE_NAME target{};
  target.header.type = DISPLAYCONFIG_DEVICE_INFO_GET_TARGET_NAME;
  target.header.size = sizeof(target);
  target.header.adapterId = path.targetInfo.adapterId;
  target.header.id = path.targetInfo.id;
  if (DisplayConfigGetDeviceInfo(&target.header) != ERROR_SUCCESS) return {};
  return Utf8FromUtf16(target.monitorDevicePath);
}

std::string DisplayIdentity(HMONITOR monitor) {
  MONITORINFOEXW info{};
  info.cbSize = sizeof(info);
  DisplayLayout layout;
  if (!GetMonitorInfoW(monitor, &info) || !layout.Read()) return {};
  std::string identity;
  for (const auto& path : layout.paths) {
    if (!MatchesGdiDevice(path, info.szDevice)) continue;
    if (!identity.empty()) return {};
    identity = TargetPath(path);
  }
  return identity;
}

HMONITOR FindDisplayByIdentity(const std::string& identity) {
  DisplayLayout layout;
  if (!layout.Read()) return nullptr;
  struct Search {
    const std::string& identity;
    const DisplayLayout& layout;
    HMONITOR match = nullptr;
  } search{identity, layout};
  const auto completed = EnumDisplayMonitors(nullptr, nullptr,
      [](HMONITOR monitor, HDC, LPRECT, LPARAM data) -> BOOL {
        auto& search = *reinterpret_cast<Search*>(data);
        MONITORINFOEXW info{};
        info.cbSize = sizeof(info);
        if (!GetMonitorInfoW(monitor, &info)) return TRUE;
        const auto match = std::any_of(search.layout.paths.begin(),
            search.layout.paths.end(), [&](const auto& path) {
              return MatchesGdiDevice(path, info.szDevice) &&
                  TargetPath(path) == search.identity;
            });
        if (!match) return TRUE;
        if (search.match) return FALSE;
        search.match = monitor;
        return TRUE;
      }, reinterpret_cast<LPARAM>(&search));
  return completed ? search.match : nullptr;
}

std::string HdrStatus(const DisplayLayout& layout, const wchar_t* name) {
  const DISPLAYCONFIG_PATH_INFO* target = nullptr;
  for (const auto& path : layout.paths) {
    if (!MatchesGdiDevice(path, name)) continue;
    if (target) return "multiple";
    target = &path;
  }
  if (!target) return "unknown";
  DISPLAYCONFIG_GET_ADVANCED_COLOR_INFO_2 color{};
  color.header.type = DISPLAYCONFIG_DEVICE_INFO_GET_ADVANCED_COLOR_INFO_2;
  color.header.size = sizeof(color);
  color.header.adapterId = target->targetInfo.adapterId;
  color.header.id = target->targetInfo.id;
  if (DisplayConfigGetDeviceInfo(&color.header) == ERROR_SUCCESS) {
    if (!color.highDynamicRangeSupported) return "unsupported";
    return color.activeColorMode == DISPLAYCONFIG_ADVANCED_COLOR_MODE_HDR
        ? "on" : "off";
  }
  DISPLAYCONFIG_GET_ADVANCED_COLOR_INFO legacy{};
  legacy.header = color.header;
  legacy.header.type = DISPLAYCONFIG_DEVICE_INFO_GET_ADVANCED_COLOR_INFO;
  legacy.header.size = sizeof(legacy);
  if (DisplayConfigGetDeviceInfo(&legacy.header) != ERROR_SUCCESS) return "unknown";
  if (!legacy.advancedColorSupported) return "unsupported";
  return legacy.advancedColorEnabled ? "advancedColorOn" : "advancedColorOff";
}
constexpr UINT kTrayId = 1;
constexpr int kBrightnessUp = 101;
constexpr int kBrightnessDown = 102;
constexpr int kApplyScene = 103;
constexpr int kShowWindow = 104;
constexpr int kExit = 105;
constexpr int kSelectedUp = 106;
constexpr int kSelectedDown = 107;

NOTIFYICONDATAW TrayIcon(HWND window) {
  NOTIFYICONDATAW icon{};
  icon.cbSize = sizeof(icon);
  icon.hWnd = window;
  icon.uID = kTrayId;
  icon.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
  icon.uCallbackMessage = kTrayMessage;
  icon.hIcon = LoadIconW(GetModuleHandleW(nullptr),
                       MAKEINTRESOURCEW(IDI_APP_ICON));
  wcscpy_s(icon.szTip, L"Monitor Toolbox");
  return icon;
}

int TrayMenu(HWND window) {
  HMENU menu = CreatePopupMenu();
  if (!menu) return 0;
  AppendMenuW(menu, MF_STRING, kShowWindow, L"Open Monitor Toolbox");
  AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  AppendMenuW(menu, MF_STRING, kBrightnessUp, L"All displays: brightness +10%");
  AppendMenuW(menu, MF_STRING, kBrightnessDown, L"All displays: brightness -10%");
  AppendMenuW(menu, MF_STRING, kSelectedUp, L"Selected display: brightness +10%");
  AppendMenuW(menu, MF_STRING, kSelectedDown, L"Selected display: brightness -10%");
  AppendMenuW(menu, MF_STRING, kApplyScene, L"Apply favorite profile or scene");
  AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  AppendMenuW(menu, MF_STRING, kExit, L"Exit");
  POINT cursor{};
  GetCursorPos(&cursor);
  SetForegroundWindow(window);
  const int command = TrackPopupMenu(menu, TPM_RETURNCMD | TPM_NONOTIFY |
      TPM_RIGHTBUTTON, cursor.x, cursor.y, 0, window, nullptr);
  DestroyMenu(menu);
  PostMessageW(window, WM_NULL, 0, 0);
  return command;
}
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

FlutterWindow::FlutterWindow(const flutter::DartProject& project, bool cli)
    : project_(project), cli_(cli) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::FinishDisplayMode(bool keep) {
  if (finish_layout_) {
    KillTimer(GetHandle(), kDisplayModeTimer);
    auto finish = std::move(finish_layout_);
    finish_layout_ = {};
    return finish(keep);
  }
  if (pending_display_.empty()) return false;
  KillTimer(GetHandle(), kDisplayModeTimer);
  auto device = std::move(pending_display_);
  pending_display_.clear();
  if (keep && ChangeDisplaySettingsExW(device.c_str(), &pending_mode_,
      nullptr, CDS_UPDATEREGISTRY, nullptr) == DISP_CHANGE_SUCCESSFUL) {
    return true;
  }
  const bool restored = ChangeDisplaySettingsExW(device.c_str(), &previous_mode_,
      nullptr, 0, nullptr) == DISP_CHANGE_SUCCESSFUL;
  return !keep && restored;
}

bool FlutterWindow::StartScreenTest(HMONITOR monitor) {
  if (screen_test_active_) return false;
  MONITORINFO info{};
  info.cbSize = sizeof(info);
  window_placement_.length = sizeof(window_placement_);
  HWND window = GetHandle();
  if (!GetMonitorInfoW(monitor, &info) ||
      !GetWindowPlacement(window, &window_placement_)) return false;

  window_style_ = GetWindowLongPtrW(window, GWL_STYLE);
  screen_test_monitor_ = monitor;
  screen_test_active_ = true;
  if (IsZoomed(window)) ShowWindow(window, SW_RESTORE);
  SetWindowLongPtrW(window, GWL_STYLE, window_style_ &
      ~(WS_OVERLAPPEDWINDOW | WS_MAXIMIZE | WS_MINIMIZE));
  if (FitScreenTest()) return true;
  EndScreenTest();
  return false;
}

bool FlutterWindow::FitScreenTest() {
  MONITORINFO info{};
  info.cbSize = sizeof(info);
  if (!GetMonitorInfoW(screen_test_monitor_, &info)) return false;
  const auto& bounds = info.rcMonitor;
  RECT window{};
  const HWND hwnd = GetHandle();
  if (GetWindowRect(hwnd, &window) && EqualRect(&bounds, &window) &&
      (GetWindowLongPtrW(hwnd, GWL_EXSTYLE) & WS_EX_TOPMOST)) return true;
  return SetWindowPos(hwnd, HWND_TOPMOST, bounds.left, bounds.top,
                      bounds.right - bounds.left, bounds.bottom - bounds.top,
                      SWP_FRAMECHANGED | SWP_SHOWWINDOW) != FALSE;
}

void FlutterWindow::NotifyScreenTestEnded() {
  EndScreenTest();
  flutter::MethodChannel<flutter::EncodableValue> screen_test(
      flutter_controller_->engine()->messenger(), "monitor_toolbox/screen_test",
      &flutter::StandardMethodCodec::GetInstance());
  screen_test.InvokeMethod("ended", nullptr);
}

void FlutterWindow::EndScreenTest() {
  if (!screen_test_active_) return;
  screen_test_active_ = false;
  screen_test_monitor_ = nullptr;
  HWND window = GetHandle();
  SetWindowLongPtrW(window, GWL_STYLE, window_style_ &
      ~(WS_MAXIMIZE | WS_MINIMIZE));
  SetWindowPlacement(window, &window_placement_);
  SetWindowPos(window, HWND_NOTOPMOST, 0, 0, 0, 0,
               SWP_NOMOVE | SWP_NOSIZE | SWP_FRAMECHANGED | SWP_NOACTIVATE);
}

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
  mode.SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() == "identity") {
      const auto handle = call.arguments() ? call.arguments()->TryGetLongValue()
                                           : std::nullopt;
      result->Success(flutter::EncodableValue(handle
          ? DisplayIdentity(reinterpret_cast<HMONITOR>(*handle)) : std::string{}));
      return;
    }
    if (call.method_name() == "resolve") {
      const auto* identity = call.arguments()
          ? std::get_if<std::string>(call.arguments()) : nullptr;
      const auto monitor = identity && !identity->empty()
          ? FindDisplayByIdentity(*identity) : nullptr;
      result->Success(flutter::EncodableValue(reinterpret_cast<int64_t>(monitor)));
      return;
    }
    if (call.method_name() == "current") {
      result->Success(CurrentMode(call.arguments()));
      return;
    }
    if (call.method_name() == "confirm" || call.method_name() == "restore") {
      result->Success(flutter::EncodableValue(
          FinishDisplayMode(call.method_name() == "confirm")));
      return;
    }
    if (call.method_name() == "layoutInfo" || call.method_name() == "layoutPreview") {
      const auto* args = call.arguments();
      const bool preview = call.method_name() == "layoutPreview";
      const auto* list = preview && args ? std::get_if<flutter::EncodableList>(args) : nullptr;
      const auto handle = preview
          ? (list && list->size() == 4 ? list->at(0).TryGetLongValue() : std::nullopt)
          : (args ? args->TryGetLongValue() : std::nullopt);
      const auto* action = list && list->size() == 4
          ? std::get_if<std::string>(&list->at(1)) : nullptr;
      const bool topology = action && (*action == "clone" || *action == "extend");
      MONITORINFOEXW info{};
      info.cbSize = sizeof(info);
      DisplayLayout previous;
      if ((!topology && (!handle || !GetMonitorInfoW(reinterpret_cast<HMONITOR>(*handle), &info))) ||
          !previous.Read()) {
        result->Error("layout", "Display configuration is unavailable");
        return;
      }
      if (!preview) {
        result->Success(flutter::EncodableValue(flutter::EncodableList{
            flutter::EncodableValue(static_cast<bool>(info.dwFlags & MONITORINFOF_PRIMARY)),
            flutter::EncodableValue(static_cast<int32_t>(info.rcMonitor.left)),
            flutter::EncodableValue(static_cast<int32_t>(info.rcMonitor.top)),
            flutter::EncodableValue(HdrStatus(previous, info.szDevice))}));
        return;
      }
      if (!action || finish_layout_ || !pending_display_.empty()) {
        result->Error("layout", "Invalid request or another preview is pending");
        return;
      }
      DisplayLayout next = previous;
      const UINT32 topology_flag = *action == "clone" ? SDC_TOPOLOGY_CLONE : SDC_TOPOLOGY_EXTEND;
      if (!topology) {
        const auto x = list->at(2).TryGetLongValue();
        const auto y = list->at(3).TryGetLongValue();
        const auto path = std::find_if(next.paths.begin(), next.paths.end(),
            [&](const auto& entry) { return MatchesGdiDevice(entry, info.szDevice); });
        if ((*action != "primary" && *action != "position") || !x || !y ||
            *x < -100000 || *x > 100000 || *y < -100000 || *y > 100000 ||
            path == next.paths.end() || path->sourceInfo.modeInfoIdx >= next.modes.size() ||
            next.modes[path->sourceInfo.modeInfoIdx].infoType != DISPLAYCONFIG_MODE_INFO_TYPE_SOURCE ||
            (*action == "position" && (info.dwFlags & MONITORINFOF_PRIMARY))) {
          result->Error("layout", "Position cannot be changed for this display");
          return;
        }
        auto& source = next.modes[path->sourceInfo.modeInfoIdx].sourceMode;
        if (*action == "primary") {
          const auto origin = source.position;
          for (auto& entry : next.modes) {
            if (entry.infoType != DISPLAYCONFIG_MODE_INFO_TYPE_SOURCE) continue;
            entry.sourceMode.position.x -= origin.x;
            entry.sourceMode.position.y -= origin.y;
          }
        } else {
          source.position.x = static_cast<LONG>(*x);
          source.position.y = static_cast<LONG>(*y);
        }
      }
      const bool valid = topology
          ? SetDisplayConfig(0, nullptr, 0, nullptr, SDC_VALIDATE | topology_flag) == ERROR_SUCCESS
          : next.Set(SDC_VALIDATE);
      if (!valid || !SetTimer(GetHandle(), kDisplayModeTimer, kDisplayModeTimeout, nullptr)) {
        result->Error("layout", "Windows rejected the requested layout");
        return;
      }
      const bool applied = topology
          ? SetDisplayConfig(0, nullptr, 0, nullptr, SDC_APPLY | topology_flag) == ERROR_SUCCESS
          : next.Set(SDC_APPLY);
      finish_layout_ = [previous = std::move(previous)](bool keep) mutable {
        if (keep) {
          DisplayLayout current;
          if (current.Read() && current.Set(SDC_APPLY | SDC_SAVE_TO_DATABASE)) return true;
        }
        const bool restored = previous.Set(SDC_APPLY | SDC_SAVE_TO_DATABASE);
        return !keep && restored;
      };
      if (!applied) {
        FinishDisplayMode(false);
        result->Error("layout", "The display layout could not be applied");
        return;
      }
      result->Success(flutter::EncodableValue(static_cast<int32_t>(kDisplayModeTimeout)));
      return;
    }
    if (call.method_name() != "list" && call.method_name() != "preview") {
      result->NotImplemented();
      return;
    }
    const auto* args = call.arguments();
    const auto* list = args ? std::get_if<flutter::EncodableList>(args) : nullptr;
    const bool preview = call.method_name() == "preview";
    const auto handle = preview
        ? (list && list->size() == 3 ? list->at(0).TryGetLongValue() : std::nullopt)
        : (args ? args->TryGetLongValue() : std::nullopt);
    MONITORINFOEXW info{};
    info.cbSize = sizeof(info);
    if (!handle || !GetMonitorInfoW(reinterpret_cast<HMONITOR>(*handle), &info)) {
      result->Error("display_mode", "Selected display is unavailable");
      return;
    }
    DEVMODEW current{};
    current.dmSize = sizeof(current);
    if (!EnumDisplaySettingsW(info.szDevice, ENUM_CURRENT_SETTINGS, &current)) {
      result->Error("display_mode", "Could not read the current display mode");
      return;
    }
    if (!preview) {
      flutter::EncodableList modes;
      std::set<std::tuple<DWORD, DWORD, DWORD, DWORD>> seen;
      DEVMODEW entry{};
      entry.dmSize = sizeof(entry);
      for (DWORD index = 0; EnumDisplaySettingsExW(info.szDevice, index,
                                                     &entry, EDS_ROTATEDMODE); ++index) {
        if (entry.dmBitsPerPel != current.dmBitsPerPel ||
            !seen.emplace(entry.dmPelsWidth, entry.dmPelsHeight,
                          entry.dmDisplayFrequency, entry.dmDisplayOrientation).second) continue;
        modes.emplace_back(flutter::EncodableList{
            flutter::EncodableValue(static_cast<int32_t>(index)),
            flutter::EncodableValue(static_cast<int32_t>(entry.dmPelsWidth)),
            flutter::EncodableValue(static_cast<int32_t>(entry.dmPelsHeight)),
            flutter::EncodableValue(static_cast<int32_t>(entry.dmDisplayFrequency)),
            flutter::EncodableValue(static_cast<int32_t>(entry.dmDisplayOrientation))});
      }
      result->Success(flutter::EncodableValue(modes));
      return;
    }
    if (!pending_display_.empty() || finish_layout_) {
      result->Error("display_mode", "A display change is already pending");
      return;
    }
    const auto index = list->at(1).TryGetLongValue();
    const auto* expected = std::get_if<flutter::EncodableList>(&list->at(2));
    DEVMODEW next{};
    next.dmSize = sizeof(next);
    if (!index || *index < 0 || *index > MAXDWORD || !expected || expected->size() != 4 ||
        !EnumDisplaySettingsExW(info.szDevice, 0, &next, EDS_ROTATEDMODE) ||
        !EnumDisplaySettingsExW(info.szDevice, static_cast<DWORD>(*index), &next, EDS_ROTATEDMODE) ||
        next.dmBitsPerPel != current.dmBitsPerPel ||
        expected->at(0).TryGetLongValue() != next.dmPelsWidth ||
        expected->at(1).TryGetLongValue() != next.dmPelsHeight ||
        expected->at(2).TryGetLongValue() != next.dmDisplayFrequency ||
        expected->at(3).TryGetLongValue() != next.dmDisplayOrientation) {
      result->Error("display_mode", "Mode list changed. Refresh and try again.");
      return;
    }
    next.dmFields = DM_PELSWIDTH | DM_PELSHEIGHT | DM_BITSPERPEL |
        DM_DISPLAYFREQUENCY | DM_DISPLAYORIENTATION | DM_DISPLAYFLAGS;
    current.dmFields = next.dmFields;
    if (ChangeDisplaySettingsExW(info.szDevice, &next, nullptr,
                                CDS_TEST, nullptr) != DISP_CHANGE_SUCCESSFUL ||
        !SetTimer(GetHandle(), kDisplayModeTimer, kDisplayModeTimeout, nullptr)) {
      result->Error("display_mode", "Windows rejected the requested mode");
      return;
    }
    pending_display_ = info.szDevice;
    pending_mode_ = next;
    previous_mode_ = current;
    if (ChangeDisplaySettingsExW(info.szDevice, &next, nullptr, 0, nullptr) !=
        DISP_CHANGE_SUCCESSFUL) {
      FinishDisplayMode(false);
      result->Error("display_mode", "The display mode could not be applied");
      return;
    }
    result->Success(flutter::EncodableValue(static_cast<int32_t>(kDisplayModeTimeout)));
  });
  flutter::MethodChannel<flutter::EncodableValue> screen_test(
      flutter_controller_->engine()->messenger(), "monitor_toolbox/screen_test",
      &flutter::StandardMethodCodec::GetInstance());
  screen_test.SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() == "end") {
      EndScreenTest();
      result->Success();
    } else if (call.method_name() == "start") {
      const auto handle = call.arguments() ? call.arguments()->TryGetLongValue()
                                           : std::nullopt;
      if (handle && StartScreenTest(reinterpret_cast<HMONITOR>(*handle))) {
        result->Success();
      } else {
        result->Error("screen_test", "Could not enter full screen on this display");
      }
    } else {
      result->NotImplemented();
    }
  });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());
  if (cli_) return true;
  DEV_BROADCAST_DEVICEINTERFACE_W monitor_filter{};
  monitor_filter.dbcc_size = sizeof(monitor_filter);
  monitor_filter.dbcc_devicetype = DBT_DEVTYP_DEVICEINTERFACE;
  monitor_filter.dbcc_classguid = GUID_DEVINTERFACE_MONITOR;
  monitor_notifications_ = RegisterDeviceNotificationW(
      GetHandle(), &monitor_filter, DEVICE_NOTIFY_WINDOW_HANDLE);
  taskbar_created_ = RegisterWindowMessageW(L"TaskbarCreated");
  auto icon = TrayIcon(GetHandle());
  tray_added_ = Shell_NotifyIconW(NIM_ADD, &icon) != FALSE;
  flutter::MethodChannel<flutter::EncodableValue> desktop(
      flutter_controller_->engine()->messenger(), "monitor_toolbox/desktop",
      &flutter::StandardMethodCodec::GetInstance());
  desktop.SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() != "enableHotkeys") {
      result->NotImplemented();
      return;
    }
    if (!hotkeys_registered_) {
      constexpr UINT modifiers = MOD_CONTROL | MOD_ALT | MOD_NOREPEAT;
      HWND window = GetHandle();
      hotkeys_registered_ = RegisterHotKey(window, kBrightnessUp, modifiers, VK_UP) &&
          RegisterHotKey(window, kBrightnessDown, modifiers, VK_DOWN) &&
          RegisterHotKey(window, kApplyScene, modifiers, 'M');
      if (!hotkeys_registered_) {
        UnregisterHotKey(window, kBrightnessUp);
        UnregisterHotKey(window, kBrightnessDown);
        UnregisterHotKey(window, kApplyScene);
      }
    }
    result->Success(flutter::EncodableValue(hotkeys_registered_));
  });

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
  if (monitor_notifications_) {
    UnregisterDeviceNotification(monitor_notifications_);
    monitor_notifications_ = nullptr;
  }
  if (flutter_controller_) {
    FinishDisplayMode(false);
    auto icon = TrayIcon(GetHandle());
    if (tray_added_) Shell_NotifyIconW(NIM_DELETE, &icon);
    UnregisterHotKey(GetHandle(), kBrightnessUp);
    UnregisterHotKey(GetHandle(), kBrightnessDown);
    UnregisterHotKey(GetHandle(), kApplyScene);
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (message == WM_TIMER && wparam == kDisplayModeTimer) {
    FinishDisplayMode(false);
    return 0;
  }
  if (flutter_controller_ && taskbar_created_ && message == taskbar_created_) {
    auto icon = TrayIcon(hwnd);
    tray_added_ = Shell_NotifyIconW(NIM_ADD, &icon) != FALSE;
    return 0;
  }
  if (message == WM_CLOSE && tray_added_) {
    FinishDisplayMode(false);
    if (screen_test_active_) NotifyScreenTestEnded();
    ShowWindow(hwnd, SW_HIDE);
    return 0;
  }
  if (message == WM_DESTROY && tray_added_) {
    auto icon = TrayIcon(hwnd);
    Shell_NotifyIconW(NIM_DELETE, &icon);
    tray_added_ = false;
  }
  if ((message == kTrayMessage || message == WM_HOTKEY) && flutter_controller_) {
    const int command = message == WM_HOTKEY ? static_cast<int>(wparam) :
        lparam == WM_RBUTTONUP ? TrayMenu(hwnd) :
        lparam == WM_LBUTTONDBLCLK ? kShowWindow : 0;
    if (command == kExit) {
      Destroy();
    } else if (command == kShowWindow) {
      ShowWindow(hwnd, IsIconic(hwnd) ? SW_RESTORE : SW_SHOW);
      SetForegroundWindow(hwnd);
    } else if (command) {
      flutter::MethodChannel<flutter::EncodableValue> desktop(
          flutter_controller_->engine()->messenger(), "monitor_toolbox/desktop",
          &flutter::StandardMethodCodec::GetInstance());
      const char* action = command == kApplyScene ? "favorite" :
          command == kSelectedUp ? "selectedUp" :
          command == kSelectedDown ? "selectedDown" :
          command == kBrightnessUp ? "allUp" : "allDown";
      desktop.InvokeMethod(action, nullptr);
    }
    return 0;
  }
  bool monitor_changed = false;
  if (message == WM_DEVICECHANGE && lparam &&
      (wparam == DBT_DEVICEARRIVAL || wparam == DBT_DEVICEREMOVECOMPLETE)) {
    const auto* device = reinterpret_cast<const DEV_BROADCAST_HDR*>(lparam);
    if (device->dbch_devicetype == DBT_DEVTYP_DEVICEINTERFACE &&
        device->dbch_size >= offsetof(DEV_BROADCAST_DEVICEINTERFACE_W, dbcc_name)) {
      const auto* interface_info =
          reinterpret_cast<const DEV_BROADCAST_DEVICEINTERFACE_W*>(device);
      monitor_changed = IsEqualGUID(interface_info->dbcc_classguid,
                                    GUID_DEVINTERFACE_MONITOR);
    }
  }
  if ((message == WM_DISPLAYCHANGE || monitor_changed) && flutter_controller_ && !cli_) {
    if (screen_test_active_ && !FitScreenTest()) NotifyScreenTestEnded();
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

  if (message == WM_DPICHANGED && screen_test_active_) {
    if (!FitScreenTest()) NotifyScreenTestEnded();
    return 0;
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
