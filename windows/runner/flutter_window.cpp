#include "flutter_window.h"

#include <optional>

#include <flutter/standard_method_codec.h>

#include "flutter/generated_plugin_registrant.h"

#ifndef WDA_EXCLUDEFROMCAPTURE
#define WDA_EXCLUDEFROMCAPTURE 0x00000011
#endif

namespace {

bool IsCaptureProtected(HWND hwnd) {
  DWORD affinity = WDA_NONE;
  return ::GetWindowDisplayAffinity(hwnd, &affinity) &&
         (affinity == WDA_EXCLUDEFROMCAPTURE || affinity == WDA_MONITOR);
}

bool EnableCaptureProtection(HWND hwnd) {
  if (::SetWindowDisplayAffinity(hwnd, WDA_EXCLUDEFROMCAPTURE) &&
      IsCaptureProtected(hwnd)) {
    return true;
  }
  return ::SetWindowDisplayAffinity(hwnd, WDA_MONITOR) &&
         IsCaptureProtected(hwnd);
}

bool ResetCaptureProtection(HWND hwnd) {
  DWORD affinity = WDA_MONITOR;
  return ::SetWindowDisplayAffinity(hwnd, WDA_NONE) &&
         ::GetWindowDisplayAffinity(hwnd, &affinity) && affinity == WDA_NONE;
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
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  // Capture exclusion is applied to the top-level HWND, never the Flutter
  // surface. Multiple protected routes can overlap during navigation.
  capture_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "gr8/content_protection",
          &flutter::StandardMethodCodec::GetInstance());
  capture_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "preflight") {
          // The gate is visible but no learner content is mounted yet.
          if (capture_leases_ != 0) {
            result->Error("capture_busy", "Protected route is closing");
            return;
          }
          const bool enabled = EnableCaptureProtection(GetHandle());
          capture_reset_pending_ = !ResetCaptureProtection(GetHandle());
          flutter_controller_->ForceRedraw();
          if (!enabled || capture_reset_pending_) {
            result->Error("capture_unavailable", "Capture preflight failed");
            return;
          }
          result->Success();
          return;
        }
        if (call.method_name() == "acquire") {
          if (!EnableCaptureProtection(GetHandle())) {
            if (capture_leases_ == 0) {
              capture_reset_pending_ = !ResetCaptureProtection(GetHandle());
            }
            result->Error("capture_unavailable", "Capture protection failed");
            return;
          }
          capture_reset_pending_ = false;
          ++capture_leases_;
          result->Success();
          return;
        }
        if (call.method_name() == "release") {
          if (capture_leases_ > 0) {
            --capture_leases_;
          }
          if (capture_leases_ == 0) {
            capture_reset_pending_ = !ResetCaptureProtection(GetHandle());
            ::RedrawWindow(GetHandle(), nullptr, nullptr,
                           RDW_INVALIDATE | RDW_ALLCHILDREN);
            flutter_controller_->ForceRedraw();
            if (capture_reset_pending_) {
              result->Error("capture_unavailable", "Capture reset failed");
              return;
            }
          }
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
  if (GetHandle()) {
    ResetCaptureProtection(GetHandle());
  }
  capture_leases_ = 0;
  capture_reset_pending_ = false;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // A capture UI can temporarily take foreground activation. Redraw the
  // existing view on return instead of hiding or replacing the application.
  if (message == WM_ACTIVATEAPP && wparam && flutter_controller_) {
    if (capture_leases_ == 0 && capture_reset_pending_) {
      capture_reset_pending_ = !ResetCaptureProtection(hwnd);
    }
    ::RedrawWindow(hwnd, nullptr, nullptr, RDW_INVALIDATE | RDW_ALLCHILDREN);
    flutter_controller_->ForceRedraw();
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
