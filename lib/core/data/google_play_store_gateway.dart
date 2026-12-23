import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart'
    show InAppPurchasePlatform;

abstract interface class PlayStoreGateway {
  Stream<List<PurchaseDetails>> get purchases;

  Future<ProductDetailsResponse> queryProducts(Set<String> ids);
  Future<QueryPurchaseDetailsResponse> queryPurchases();
  Future<bool> buy(ProductDetails product);
  Future<void> acknowledge(PurchaseDetails purchase);
}

class GooglePlayStoreGateway implements PlayStoreGateway {
  InAppPurchase get _plugin => InAppPurchase.instance;

  @override
  Stream<List<PurchaseDetails>> get purchases => _plugin.purchaseStream;

  @override
  Future<ProductDetailsResponse> queryProducts(Set<String> ids) =>
      _plugin.queryProductDetails(ids);

  @override
  Future<QueryPurchaseDetailsResponse> queryPurchases() => _plugin
      .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
      .queryPastPurchases();

  @override
  Future<bool> buy(ProductDetails product) => _plugin.buyNonConsumable(
    purchaseParam: PurchaseParam(productDetails: product),
  );

  @override
  Future<void> acknowledge(PurchaseDetails purchase) async {
    // The generic API returns void. Android exposes non-OK billing replies.
    final platform =
        InAppPurchasePlatform.instance as InAppPurchaseAndroidPlatform;
    final result = await platform.completePurchase(purchase);
    if (result.responseCode != BillingResponse.ok) {
      throw StateError('Play acknowledgement failed: ${result.responseCode}');
    }
  }
}
