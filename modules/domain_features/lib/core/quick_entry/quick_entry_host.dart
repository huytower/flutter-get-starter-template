import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

abstract interface class QuickEntryHost {
  RxString get amountStr;
  TextEditingController get noteController;
  RxBool get hasSubmitting;
  RxString get currencyCode;
  Rx<String?> get selectedWalletId;
  Rx<String?> get pendingPrefillCategoryId;
  RxList<WalletEntity> get wallets;

  String get quickEntryCategoryType;
  List<String>? get quickEntryCategoryGroupIds;
  bool get quickEntryShowsCategoryInLabel;
  bool get quickEntryHasSelectableCategory;
  List<String> get quickEntryAvailableCategoryIds;

  Future<void> refreshParent();
  void applyQuickEntryCategory(String categoryId);
  void applyResolvedCategory(CategoryEntity category);
  void setWalletId(String id);
  void setParsedDate(DateTime? parsed);
  void hideKeypad();
}
