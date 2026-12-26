import 'dart:async';

/// Callback signature invoked when a Form.io submission passes validation.
///
/// Accepts both synchronous `void` handlers and asynchronous `Future<void>`
/// handlers. While an asynchronous `Future` returned by this callback is in
/// flight, `FormioController.isSubmitting` remains `true`, disabling submit
/// buttons and displaying an inline loading indicator to prevent duplicate API
/// requests.
typedef FormioSubmitCallback = FutureOr<void> Function(
  Map<String, Object?> submissionData,
);
