import 'package:cloud_functions/cloud_functions.dart';
import 'package:injectable/injectable.dart';

@module
abstract class FinancialFunctionsModule {
  @lazySingleton
  FirebaseFunctions get financialFunctions =>
      FirebaseFunctions.instanceFor(region: 'asia-southeast1');
}
