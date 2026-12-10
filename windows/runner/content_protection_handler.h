#ifndef RUNNER_CONTENT_PROTECTION_HANDLER_H_
#define RUNNER_CONTENT_PROTECTION_HANDLER_H_

#include <windows.h>
#include <flutter/method_channel.h>

#include <memory>
#include <vector>

// The one Windows capture channel. Learner content is gated until enable
// completes; no request is applied against the still-hidden startup window.
class ContentProtectionHandler {
 public:
  ContentProtectionHandler(flutter::BinaryMessenger* messenger, HWND hwnd);
  void OnWindowShown();

 private:
  using Result = flutter::MethodResult<flutter::EncodableValue>;
  void Enable(std::unique_ptr<Result> result);

  HWND hwnd_;
  bool window_shown_ = false;
  std::vector<std::unique_ptr<Result>> pending_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
};

#endif  // RUNNER_CONTENT_PROTECTION_HANDLER_H_
