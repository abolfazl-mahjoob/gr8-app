#include "flutter_window.h"

#include <optional>

#include <flutter/standard_method_codec.h>

#include "flutter/generated_plugin_registrant.h"

#ifndef WDA_EXCLUDEFROMCAPTURE
#define WDA_EXCLUDEFROMCAPTURE 0x00000011
#endif

namespace {

// Windows before 10 version 2004 silently treats exclusion as a
// monitor-only mask. The runner manifest declares Windows 10/11 support.
bool SupportsCaptureExclusion() {
  OSVERSIONINFOEXW minimum = {};
  minimum.dwOSVersionInfoSize = sizeof(minimum);
  minimum.dwMajorVersion = 10;
  minimum.dwMinorVersion = 0;
  minimum.dwBuildNumber = 19041;
  DWORDLONG conditions = 0;
  VER_SET_CONDITION(conditions, VER_MAJORVERSION, VER_GREATER_EQUAL);
  VER_SET_CONDITION(conditions, VER_MINORVERSION, VER_GREATER_EQUAL);
  VER_SET_CONDITION(conditions, VER_BUILDNUMBER, VER_GREATER_EQUAL);
  return ::VerifyVersionInfoW(
      &minimum, VER_MAJORVERSION | VER_MINORVERSION | VER_BUILDNUMBER,
      conditions) != FALSE;
}

bool IsCaptureProtected(HWND hwnd) {
  DWORD affinity = WDA_NONE;
  return ::GetWindowDisplayAffinity(hwnd, &affinity) &&
         affinity == WDA_EXCLUDEFROMCAPTURE;
}

bool EnableCaptureProtection(HWND hwnd) {
  return ::SetWindowDisplayAffinity(hwnd, WDA_EXCLUDEFROMCAPTURE) &&
         IsCaptureProtected(hwnd);
}

// Keep the affinity stable for the lifetime of the top-level window. Avoid
// recreating the compositor's capture state during route/focus transitions.
bool EnsureCaptureProtection(HWND hwnd) {
  return SupportsCaptureExclusion() &&
         (IsCaptureProtected(hwnd) || EnableCaptureProtection(hwnd));
}

constexpr UINT kRefreshProtectedWindow = WM_APP + 0x47;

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
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  // Protect the hidden top-level HWND before showing learner content.
  // If the initial attempt fails, the Dart gate remains closed and can retry.
  EnsureCaptureProtection(GetHandle());
  capture_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "gr8/content_protection",
          &flutter::StandardMethodCodec::GetInstance());
  capture_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "preflight" ||
            call.method_name() == "acquire") {
          if (!EnsureCaptureProtection(GetHandle())) {
            result->Error("capture_unavailable", "Capture protection failed");
            return;
          }
          result->Success();
          return;
        }
        if (call.method_name() == "release") {
          // A route ends, not the process-wide protection policy. Never
          // disable affinity while the GR8 window is alive.
          result->Success();
          return;
        }
        result->NotImplemented();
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
  capture_channel_.reset();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Post a redraw after activation handling rather than reentering the
  // Flutter/DWM message path while Windows restores foreground focus.
  if (flutter_controller_ &&
      ((message == WM_ACTIVATEAPP && wparam) ||
       (message == WM_ACTIVATE && LOWORD(wparam) != WA_INACTIVE))) {
    ::PostMessage(hwnd, kRefreshProtectedWindow, 0, 0);
  }
  if (message == kRefreshProtectedWindow && flutter_controller_) {
    ::RedrawWindow(hwnd, nullptr, nullptr, RDW_INVALIDATE | RDW_ALLCHILDREN);
    flutter_controller_->ForceRedraw();
    return 0;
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
