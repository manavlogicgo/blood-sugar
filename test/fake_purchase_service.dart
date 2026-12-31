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

  /// Google Play answers when this completes.
  Future<void>? answer;

  @override
  Stream<List<PurchaseDetails>> get updates => controller.stream;

  @override
  Future<List<PremiumPlanModel>> loadPlans(Set<String> ids) async =>
      plans.where((plan) => ids.contains(plan.productId)).toList();

  @override
  Future<List<PurchaseDetails>?> activePurchases() async {
    await answer;
    return active;
  }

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
        serverVerificationData: id.isEmpty ? '' : 'token',
        source: 'google_play',
      ),
    )..pendingCompletePurchase = true;

PremiumPlanModel fakePlan(
  String id,
  double price, [
  PeriodUnit? unit,
]) =>
    PremiumPlanModel(
      product: ProductDetails(
        id: id,
        title: id,
        description: '',
        price: '\$$price',
        rawPrice: price,
        currencyCode: 'USD',
      ),
      price: '\$$price',
      rawPrice: price,
      currencyCode: 'USD',
      period: unit == null ? null : PlanPeriod(1, unit),
    );

final fakePlans = [
  fakePlan('yearly_pro', 19.99, PeriodUnit.year),
  fakePlan('weekly_pro', 1.49, PeriodUnit.week),
  fakePlan('monthly_pro', 2.99, PeriodUnit.month),
  fakePlan('lifetime_pro', 39.99),
  fakePlan('yearly_pro_offer', 11.99, PeriodUnit.year),
];
