import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

import '../../../wallet/domain/repositories/wallet_repository.dart';

/// The wallets the report can be filtered by.
@injectable
class ReportWalletOptions {
  ReportWalletOptions(this._walletRepository);

  final WalletRepository _walletRepository;

  final RxList<WalletEntity> wallets = <WalletEntity>[].obs;

  Future<void> load() async {
    final result = await _walletRepository.getWallets();
    result.when((walletList) => wallets.assignAll(walletList), (_) {});
  }
}
