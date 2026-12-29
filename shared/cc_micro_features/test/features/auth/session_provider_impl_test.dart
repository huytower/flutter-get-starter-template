import 'dart:async';

import 'package:cc_bridge/export_cc_bridge.dart';
import 'package:cc_micro_features/features/auth/domain/repositories/auth_repository.dart';
import 'package:cc_micro_features/features/auth/domain/usecases/auth_state_changes_usecase.dart';
import 'package:cc_micro_features/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:cc_micro_features/features/auth/domain/usecases/logout_usecase.dart';
import 'package:cc_micro_features/features/auth/presentation/session/session_provider_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

class _Repository implements AuthRepository {
  CcUserEntity? user = _User();
  bool hasSignOutFailure = false;
  bool hasRetainedSession = false;
  @override
  Future<Result<CcUserEntity?, CcFailure>> getCurrentUser() async =>
      Success(user);
  @override
  Stream<CcUserEntity?> authStateChanges() => const Stream.empty();
  @override
  Future<Result<Unit, CcFailure>> signOut() async {
    if (hasSignOutFailure) return const Error(CcUnknownFailure('failure'));
    if (!hasRetainedSession) user = null;
    return const Success(unit);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _User implements CcUserEntity {
  @override
  String get id => 'A';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'failed or unverified sign-out keeps the previous session and can retry',
    () async {
      final repository = _Repository();
      final session = SessionProviderImpl(
        GetCurrentUserUseCase(repository),
        AuthStateChangesUseCase(repository),
        LogoutUseCase(repository),
      );
      await Future<void>.delayed(Duration.zero);
      repository.hasSignOutFailure = true;
      await expectLater(session.clearSession(), throwsStateError);
      expect(session.currentUser?.id, 'A');
      repository.hasSignOutFailure = false;
      repository.hasRetainedSession = true;
      await expectLater(session.clearSession(), throwsStateError);
      expect(session.currentUser?.id, 'A');
      repository.hasRetainedSession = false;
      await session.clearSession();
      expect(session.currentUser, isNull);
    },
  );
}
