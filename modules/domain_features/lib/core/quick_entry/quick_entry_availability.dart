import 'quick_entry_locale_registry.dart';

/// Where AI quick entry is offered: in every region where the remote policy
/// turns the cloud AI on, and wherever the on-device parser reads the
/// language and currency (it still works offline or once the daily cloud
/// quota is used up).
abstract final class QuickEntryAvailability {
  QuickEntryAvailability._();

  /// [hasCloudEnabled] is null while the remote policy is loading: only the
  /// locally parsed regions show it then, so nothing appears and vanishes.
  static bool isOffered({
    required bool? hasCloudEnabled,
    required String? languageCode,
    required String currencyCode,
  }) {
    if (hasCloudEnabled ?? false) return true;
    return QuickEntryLocaleRegistry.supportsLocalParsing(
      languageCode: languageCode,
      currencyCode: currencyCode,
    );
  }
}
