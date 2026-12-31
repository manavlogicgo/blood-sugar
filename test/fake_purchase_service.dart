import 'dart:async';

import 'package:blood_sugar_tracker/data/models/premium_plan_model.dart';
import 'package:blood_sugar_tracker/services/premium/purchase_service.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class FakePurchaseService extends PurchaseService {
  final controller = StreamController<List<PurchaseDetails>>.broadcast();

  /// Null means Google Play cannot be reached.
  List<PurchaseDetails>? active = [];
  List<PremiumPlanModel> plans = [];
  final acknowledged = <String>[];

  @override
  Stream<List<PurchaseDetails>> get updates => controller.stream;

  @override
  Future<List<PremiumPlanModel>> loadPlans() async => plans;

  @override
  Future<List<PurchaseDetails>?> activePurchases() async => active;

  @override
  Future<bool> buy(ProductDetails product) async => true;

  @override
  Future<void> acknowledge(PurchaseDetails purchase) async =>
      acknowledged.add(purchase.productID);
}

PurchaseDetails fakePurchase(
  String id, [
  PurchaseStatus status = PurchaseStatus.purchased,
]) =>
    PurchaseDetails(
      productID: id,
      status: status,
      transactionDate: '0',
      verificationData: PurchaseVerificationData(
        localVerificationData: '',
        serverVerificationData: '',
        source: 'google_play',
      ),
    )..pendingCompletePurchase = true;
