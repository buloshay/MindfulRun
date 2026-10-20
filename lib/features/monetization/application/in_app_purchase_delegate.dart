import 'dart:async';
import 'package:in_app_purchase/in_app_purchase.dart';

/// In-App Purchase 平台抽象委托层
/// 生产环境使用 [DefaultInAppPurchaseDelegate] 代理真实 StoreKit/Google Play；
/// 测试环境使用 [TestInAppPurchaseDelegate] 提供可控交易流与内存状态。
abstract class InAppPurchaseDelegate {
  Stream<List<PurchaseDetails>> get purchaseStream;
  Future<bool> isAvailable();
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers);
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam});
  Future<void> completePurchase(PurchaseDetails purchase);
  Future<void> restorePurchases({String? applicationUserName});
  void dispose();
}

/// 生产环境默认实现，对接系统原生 InAppPurchase.instance
class DefaultInAppPurchaseDelegate implements InAppPurchaseDelegate {
  StreamSubscription<List<PurchaseDetails>>? _streamSub;
  final StreamController<List<PurchaseDetails>> _safeController =
      StreamController<List<PurchaseDetails>>.broadcast();

  DefaultInAppPurchaseDelegate() {
    try {
      _streamSub = InAppPurchase.instance.purchaseStream.listen(
        (purchases) => _safeController.add(purchases),
        onError: (e) => _safeController.addError(e),
      );
    } catch (e) {
      // 在无平台通道环境（如测试环境）安全降级
    }
  }

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _safeController.stream;

  @override
  Future<bool> isAvailable() async {
    try {
      return await InAppPurchase.instance.isAvailable();
    } catch (e) {
      return false;
    }
  }

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers) async {
    try {
      return await InAppPurchase.instance.queryProductDetails(identifiers);
    } catch (e) {
      return ProductDetailsResponse(
        productDetails: [],
        notFoundIDs: identifiers.toList(),
        error: null,
      );
    }
  }

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    try {
      return await InAppPurchase.instance.buyNonConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      return false;
    }
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    try {
      await InAppPurchase.instance.completePurchase(purchase);
    } catch (_) {}
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    try {
      await InAppPurchase.instance.restorePurchases(applicationUserName: applicationUserName);
    } catch (_) {}
  }

  @override
  void dispose() {
    _streamSub?.cancel();
    _safeController.close();
  }
}

/// 测试用委托实现，支持确定性触发交易流、模拟网络错误与恢复逻辑
class TestInAppPurchaseDelegate implements InAppPurchaseDelegate {
  final StreamController<List<PurchaseDetails>> _purchaseController =
      StreamController<List<PurchaseDetails>>.broadcast();

  bool available = true;
  Map<String, ProductDetails> mockProducts = {};
  List<PurchaseDetails> completedPurchases = [];
  bool autoEmitPurchasedOnBuy = true;
  PurchaseStatus statusToEmitOnBuy = PurchaseStatus.purchased;
  IAPError? errorToEmit;

  TestInAppPurchaseDelegate({
    this.available = true,
    this.autoEmitPurchasedOnBuy = true,
    Map<String, ProductDetails>? initialProducts,
  }) {
    if (initialProducts != null) {
      mockProducts.addAll(initialProducts);
    } else {
      _initDefaultMockProducts();
    }
  }

  void _initDefaultMockProducts() {
    mockProducts['mindfulrun_plus_monthly'] = ProductDetails(
      id: 'mindfulrun_plus_monthly',
      title: '月度漫游',
      description: '按月漫游，随时取消',
      price: '¥22',
      rawPrice: 22.0,
      currencyCode: 'CNY',
      currencySymbol: '¥',
    );
    mockProducts['mindfulrun_plus_annual'] = ProductDetails(
      id: 'mindfulrun_plus_annual',
      title: '年度伴随',
      description: '年度伴随，含7天免费试用',
      price: '¥128',
      rawPrice: 128.0,
      currencyCode: 'CNY',
      currencySymbol: '¥',
    );
    mockProducts['mindfulrun_plus_lifetime'] = ProductDetails(
      id: 'mindfulrun_plus_lifetime',
      title: '终身栖息地',
      description: '一次买断，终身解锁',
      price: '¥298',
      rawPrice: 298.0,
      currencyCode: 'CNY',
      currencySymbol: '¥',
    );
  }

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _purchaseController.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers) async {
    final found = <ProductDetails>[];
    final notFound = <String>[];
    for (final id in identifiers) {
      if (mockProducts.containsKey(id)) {
        found.add(mockProducts[id]!);
      } else {
        notFound.add(id);
      }
    }
    return ProductDetailsResponse(
      productDetails: found,
      notFoundIDs: notFound,
      error: null,
    );
  }

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    if (autoEmitPurchasedOnBuy) {
      final details = PurchaseDetails(
        purchaseID: 'mock_tx_${DateTime.now().millisecondsSinceEpoch}',
        productID: purchaseParam.productDetails.id,
        verificationData: PurchaseVerificationData(
          localVerificationData: 'mock_receipt',
          serverVerificationData: 'mock_server_receipt',
          source: 'test_store',
        ),
        transactionDate: DateTime.now().toIso8601String(),
        status: statusToEmitOnBuy,
      )
        ..error = errorToEmit
        ..pendingCompletePurchase = true;

      _purchaseController.add([details]);
    }
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    completedPurchases.add(purchase);
    purchase.pendingCompletePurchase = false;
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    final details = PurchaseDetails(
      purchaseID: 'mock_restore_${DateTime.now().millisecondsSinceEpoch}',
      productID: 'mindfulrun_plus_annual',
      verificationData: PurchaseVerificationData(
        localVerificationData: 'mock_restored_receipt',
        serverVerificationData: 'mock_restored_receipt',
        source: 'test_store',
      ),
      transactionDate: DateTime.now().toIso8601String(),
      status: PurchaseStatus.restored,
    )..pendingCompletePurchase = true;

    _purchaseController.add([details]);
  }

  /// 手动向 Stream 发射购买事件
  void emitPurchases(List<PurchaseDetails> purchases) {
    _purchaseController.add(purchases);
  }

  @override
  void dispose() {
    _purchaseController.close();
  }
}
