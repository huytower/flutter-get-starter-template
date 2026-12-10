import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

/// Turns Firebase users and linking errors into the SDK's own types.
class FirebaseUserMapper {
  const FirebaseUserMapper._();

  static CcUserEntity toEntity(firebase_auth.User user) {
    // Determine status based on Firebase properties
    CcUserStatus status = CcUserStatus.active;
    if (user.email != null && !user.emailVerified) {
      status = CcUserStatus.pendingVerification;
    }

    // Parse display name for first/last name
    String? firstName;
    String? lastName;
    // The account's own display name wins, so a name the user edited later is
    // what shows. Linking a provider (guest -> Google/Apple) does not copy the
    // provider's name onto the Firebase user, so fall back to it when the
    // account has none yet.
    final displayName = _firstNonEmpty([
      user.displayName,
      ...user.providerData.map((p) => p.displayName),
    ]);
    if (displayName != null && displayName.isNotEmpty) {
      final nameParts = displayName.trim().split(' ');
      if (nameParts.length >= 2) {
        firstName = nameParts.first;
        lastName = nameParts.sublist(1).join(' ');
      } else if (nameParts.length == 1) {
        firstName = nameParts.first;
        lastName = '';
      }
    }

    return CcUserEntity(
      id: user.uid,
      email: user.email ?? '',
      phoneNumber: user.phoneNumber,
      status: status,
      firstName: firstName ?? '',
      lastName: lastName ?? '',
      avatarUrl: _firstNonEmpty([
        user.photoURL,
        ...user.providerData.map((p) => p.photoURL),
      ]),
      hasEmailVerified: user.emailVerified,
      hasPhoneVerified: user.phoneNumber != null,
      registeredDeviceIds: const [],
      // To be populated by device service
      createdAt: user.metadata.creationTime ?? DateTime.now(),
      updatedAt: user.metadata.lastSignInTime ?? DateTime.now(),
      lastActiveAt: user.metadata.lastSignInTime,
      linkedProviderIds: user.providerData.map((p) => p.providerId).toList(),
    );
  }

  /// Firebase's two standard linking-specific error codes get clearer
  /// messages; everything else falls back to the generic server message.
  static CcFailure mapLinkException(firebase_auth.FirebaseAuthException e) {
    switch (e.code) {
      case 'credential-already-in-use':
        return const CcServerFailure(
          'This account is already linked to a different user.',
        );
      case 'provider-already-linked':
        return const CcServerFailure('This account is already linked.');
      default:
        return CcServerFailure(e.message ?? 'Server error');
    }
  }

  static String? _firstNonEmpty(Iterable<String?> values) {
    for (final value in values) {
      final trimmed = value?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }
}
