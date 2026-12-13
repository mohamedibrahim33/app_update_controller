import 'package:flutter/material.dart';

import 'policy.dart';

/// User intent. Only [UpdateResult.blocksAccess] determines admission.
enum UpdateAction {
  /// Continue or defer a nonblocking prompt.
  later,

  /// Ask the host to open its trusted store destination.
  update,

  /// Recheck the configuration before deciding.
  retry,
}

/// Labels for the default Material dialog. Supply translated values as needed.
final class UpdateStrings {
  /// English defaults. Maintenance messages from the source override [service].
  const UpdateStrings({
    this.requiredTitle = 'Update required',
    this.optionalTitle = 'Update available',
    this.maintenanceTitle = 'Maintenance',
    this.errorTitle = 'Unable to check for updates',
    this.requiredBody = 'Install the latest version to continue.',
    this.optionalBody = 'Would you like to install the new version?',
    this.service = 'The service is temporarily unavailable.',
    this.errorBody = 'Check your connection and try again.',
    this.update = 'Update now',
    this.later = 'Later',
    this.retry = 'Retry',
  });

  /// Title for a mandatory update.
  final String requiredTitle;

  /// Title for a suggested update.
  final String optionalTitle;

  /// Title during service downtime.
  final String maintenanceTitle;

  /// Title for failed checks.
  final String errorTitle;

  /// Explanation for a mandatory update.
  final String requiredBody;

  /// Explanation for an optional update.
  final String optionalBody;

  /// Fallback for maintenance without a server message.
  final String service;

  /// Recovery instructions.
  final String errorBody;

  /// Store action label.
  final String update;

  /// Deferral action label.
  final String later;

  /// Recheck action label.
  final String retry;
}

/// Displays a localized dialog and reports an action without navigating the app.
///
/// For blocked results, system back and barrier taps are disabled. Handle
/// [UpdateAction.retry] by checking again. Opening a store does not clear a
/// block. The host must keep protected content gated until a fresh check passes.
/// Set [canUpdate] when the host has a trusted store action.
Future<UpdateAction> showUpdateDialog(
  BuildContext context,
  UpdateResult result, {
  UpdateStrings strings = const UpdateStrings(),
  required bool canUpdate,
}) async {
  final (title, body) = switch (result.status) {
    UpdateStatus.current => ('', ''),
    UpdateStatus.maintenance => (
      strings.maintenanceTitle,
      result.message ?? strings.service,
    ),
    UpdateStatus.optional => (strings.optionalTitle, strings.optionalBody),
    UpdateStatus.required => (strings.requiredTitle, strings.requiredBody),
    UpdateStatus.unavailable => (strings.errorTitle, strings.errorBody),
  };
  if (result.status == UpdateStatus.current) return UpdateAction.later;
  final offer =
      canUpdate &&
      (result.status == UpdateStatus.optional ||
          result.status == UpdateStatus.required);
  final action = await showDialog<UpdateAction>(
    context: context,
    barrierDismissible: !result.blocksAccess,
    builder: (context) => PopScope(
      canPop: !result.blocksAccess,
      child: AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(body),
        actions: [
          if (!result.blocksAccess)
            TextButton(
              onPressed: () => Navigator.pop(context, UpdateAction.later),
              child: Text(strings.later),
            ),
          if (!offer || result.blocksAccess)
            TextButton(
              onPressed: () => Navigator.pop(context, UpdateAction.retry),
              child: Text(strings.retry),
            ),
          if (offer)
            FilledButton(
              onPressed: () => Navigator.pop(context, UpdateAction.update),
              child: Text(strings.update),
            ),
        ],
      ),
    ),
  );
  return action ??
      (result.blocksAccess ? UpdateAction.retry : UpdateAction.later);
}
