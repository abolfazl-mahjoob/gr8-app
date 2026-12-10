#include "content_protection_handler.h"

#include <flutter/standard_method_codec.h>
#include <utility>

#ifndef WDA_EXCLUDEFROMCAPTURE
#define WDA_EXCLUDEFROMCAPTURE 0x00000011
#endif

namespace {

// Older Windows versions silently substitute a capture mask. Reject those
// versions before calling the native API. The manifest declares Windows 10.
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

bool IsExcluded(HWND hwnd) {
  DWORD affinity = WDA_NONE;
  return ::GetWindowDisplayAffinity(hwnd, &affinity) &&
         affinity == WDA_EXCLUDEFROMCAPTURE;
}

bool ApplyCaptureProtection(HWND hwnd) {
  if (!hwnd || !SupportsCaptureExclusion()) {
    return false;
  }
  if (IsExcluded(hwnd)) {
    return true;
  }
  return ::SetWindowDisplayAffinity(hwnd, WDA_EXCLUDEFROMCAPTURE) &&
         IsExcluded(hwnd);
}

}  // namespace

ContentProtectionHandler::ContentProtectionHandler(
    flutter::BinaryMessenger* messenger, HWND hwnd)
    : hwnd_(hwnd) {
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "gr8/content_protection",
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<Result> result) {
        if (call.method_name() != "enable") {
          result->NotImplemented();
          return;
        }
        if (!window_shown_) {
          pending_.push_back(std::move(result));
          return;
        }
        Enable(std::move(result));
      });
}

void ContentProtectionHandler::OnWindowShown() {
  window_shown_ = true;
  auto pending = std::move(pending_);
  for (auto& result : pending) {
    Enable(std::move(result));
  }
}

void ContentProtectionHandler::Enable(std::unique_ptr<Result> result) {
  if (!ApplyCaptureProtection(hwnd_)) {
    result->Error("capture_unavailable", "Capture exclusion unavailable");
    return;
  }
  result->Success();
}
