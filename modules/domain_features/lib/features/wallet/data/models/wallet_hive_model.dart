import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:domain_features/core/constant/currency_constants.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/firestore/enum/sync_status.dart';
import 'package:domain_features/features/firestore/models/sync_metadata.dart';
import 'package:hive_ce/hive_ce.dart';

part 'wallet_hive_model.g.dart';

@HiveType(typeId: PrjHiveBox.WALLET_TYPE_ID)
class WalletHiveModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final int balance;

  @HiveField(3)
  final int iconCode;

  @HiveField(4)
  final String type;

  @HiveField(5)
  final DateTime createdAt;

  @HiveField(6)
  final String? remoteId;

  @HiveField(7)
  final String? syncStatus;

  @HiveField(8)
  final DateTime? lastSyncedAt;

  @HiveField(9)
  final DateTime? lastModifiedAt;

  @HiveField(10)
  final String? categoryId;

  @HiveField(11)
  final int? displayOrder;

  @HiveField(12)
  final String? currencyCode;

  @HiveField(13)
  final String? cardType;

  WalletHiveModel({
    required this.id,
    required this.name,
    required this.balance,
    required this.iconCode,
    required this.type,
    required this.createdAt,
    this.remoteId,
    this.syncStatus,
    this.lastSyncedAt,
    this.lastModifiedAt,
    this.categoryId,
    this.displayOrder = 0,
    this.currencyCode,
    this.cardType,
  });

  factory WalletHiveModel.fromEntity(WalletEntity entity) => WalletHiveModel(
    id: entity.id,
    name: entity.name,
    balance: entity.balance,
    iconCode: entity.iconCode,
    type: entity.type,
    cardType: entity.cardType.name,
    createdAt: entity.createdAt,
    lastModifiedAt: entity.updatedAt,
    categoryId: entity.categoryId,
    displayOrder: entity.displayOrder,
    currencyCode: entity.currencyCode,
  );

  WalletEntity toEntity() => WalletEntity(
    id: id,
    name: name,
    balance: balance,
    iconCode: iconCode,
    type: type,
    cardType: WalletCardType.values.firstWhere(
      (value) => value.name == cardType,
      orElse: () => WalletCardType.debit,
    ),
    createdAt: createdAt,
    updatedAt: lastModifiedAt ?? createdAt,
    categoryId: categoryId,
    displayOrder: displayOrder ?? 0,
    currencyCode: currencyCode ?? CurrencyConstants.defaultCurrencyCode,
  );

  SyncMetadata get syncMetadata => SyncMetadata(
    localId: id,
    remoteId: remoteId,
    status: syncStatus != null
        ? SyncStatus.values.firstWhere(
            (e) => e.name == syncStatus,
            orElse: () => SyncStatus.pending,
          )
        : SyncStatus.pending,
    lastSyncedAt: lastSyncedAt,
    lastModifiedAt: lastModifiedAt,
  );

  WalletHiveModel copyWithSyncMetadata(SyncMetadata metadata) {
    return WalletHiveModel(
      id: id,
      name: name,
      balance: balance,
      iconCode: iconCode,
      type: type,
      cardType: cardType,
      createdAt: createdAt,
      categoryId: categoryId,
      displayOrder: displayOrder,
      currencyCode: currencyCode,
      remoteId: metadata.remoteId,
      syncStatus: metadata.status.name,
      lastSyncedAt: metadata.lastSyncedAt,
      lastModifiedAt: metadata.lastModifiedAt,
    );
  }

  Map<String, dynamic> toFirestoreData() {
    return {
      'name': name,
      'balance': balance,
      'iconCode': iconCode,
      'type': type,
      'cardType': cardType,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt':
          lastModifiedAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'categoryId': categoryId,
      'displayOrder': displayOrder,
      'currencyCode': currencyCode ?? CurrencyConstants.defaultCurrencyCode,
    };
  }

  factory WalletHiveModel.fromFirestoreData(
    Map<String, dynamic> data,
    String localId,
  ) {
    final remoteModifiedAt = data['lastModifiedAt'] as String?;
    final parsedModifiedAt = remoteModifiedAt != null
        ? DateTime.tryParse(remoteModifiedAt)
        : null;

    return WalletHiveModel(
      id: localId,
      name: data['name'] as String,
      balance: data['balance'] as int,
      iconCode: data['iconCode'] as int,
      type: data['type'] as String,
      cardType: data['cardType'] as String?,
      createdAt:
          DateTime.tryParse(data['createdAt'] as String? ?? '') ??
          DateTime.now(),
      remoteId: data['remoteId'] as String?,
      syncStatus: SyncStatus.synced.name,
      lastSyncedAt: parsedModifiedAt,
      lastModifiedAt: parsedModifiedAt,
      categoryId: data['categoryId'] as String?,
      displayOrder: (data['displayOrder'] as num?)?.toInt() ?? 0,
      currencyCode: data['currencyCode'] as String? ?? 'VND',
    );
  }
}
