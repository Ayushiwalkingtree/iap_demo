import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class PurchaseService {
  final InAppPurchase _iap = InAppPurchase.instance;

  final Set<String> _productIds = {'article', 'ebook_test', 'audio'};
  final Map<String, ProductDetails> _productById = {};

  late StreamSubscription<List<PurchaseDetails>> _subscription;

  Future<List<ProductDetails>> fetchProducts() async {
    final bool available = await _iap.isAvailable();

    if (!available) {
      print("IAP not available");
      return [];
    }

    final response = await _iap.queryProductDetails(_productIds);
    _productById
      ..clear()
      ..addEntries(
        response.productDetails.map((product) => MapEntry(product.id, product)),
      );

    print("Products: ${response.productDetails}");
    print("Not found: ${response.notFoundIDs}");
    print(
      "Query error: ${response.error?.code} | ${response.error?.message}",
    );

    return response.productDetails;
  }

  void buy(ProductDetails product) {
    _productById[product.id] = product;
    final purchaseParam = PurchaseParam(productDetails: product);

    _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  void listenPurchase(Function(String status, String? productId) onUpdate) {
    _subscription = _iap.purchaseStream.listen((purchases) async {
      for (final purchase in purchases) {
        await _logPurchaseDetails(purchase);

        switch (purchase.status) {
          case PurchaseStatus.purchased:
            onUpdate("success", purchase.productID);
            break;

          case PurchaseStatus.error:
            onUpdate("failed", null);
            break;

          case PurchaseStatus.pending:
            onUpdate("pending", null);
            break;

          case PurchaseStatus.canceled:
            onUpdate("cancelled", null);
            break;

          case PurchaseStatus.restored:
            onUpdate("success", purchase.productID);
            break;
        }

        if (purchase.pendingCompletePurchase) {
          await _iap.completePurchase(purchase);
        }
      }
    });
  }

  Future<ProductDetails?> _resolveProduct(String productId) async {
    if (productId.isEmpty) {
      return null;
    }

    final cached = _productById[productId];
    if (cached != null) {
      return cached;
    }

    final response = await _iap.queryProductDetails({productId});
    if (response.productDetails.isNotEmpty) {
      final product = response.productDetails.first;
      _productById[product.id] = product;
      return product;
    }

    debugPrint("Price not found for productID: $productId");
    return null;
  }

  Future<void> _logPurchaseDetails(PurchaseDetails purchase) async {
    final product = await _resolveProduct(purchase.productID);

    debugPrint("pendingCompletePurchase: ${purchase.pendingCompletePurchase}");
    debugPrint("verificationData.source: ${purchase.verificationData.source}");
    debugPrint(
      "verificationData.localVerificationData: "
      "${purchase.verificationData.localVerificationData}",
    );
    debugPrint(
      "verificationData.serverVerificationData: "
      "${purchase.verificationData.serverVerificationData}",
    );
    debugPrint("resolvedAmount: ${product?.price ?? 'N/A'}");

    final Map<String, dynamic> payload = {
      "runtimeType": purchase.runtimeType.toString(),
      "status": purchase.status.name,
      "productID": purchase.productID,
      "amount": product?.price,
      "rawAmount": product?.rawPrice,
      "currencyCode": product?.currencyCode,
      "purchaseID": purchase.purchaseID,
      "transactionDate": purchase.transactionDate,
      "pendingCompletePurchase": purchase.pendingCompletePurchase,
      "verificationData": {
        "source": purchase.verificationData.source,
        "localVerificationData": purchase.verificationData.localVerificationData,
        "serverVerificationData":
            purchase.verificationData.serverVerificationData,
      },
      "error": purchase.error == null
          ? null
          : {
              "source": purchase.error!.source,
              "code": purchase.error!.code,
              "message": purchase.error!.message,
              "details": purchase.error!.details,
            },
    };

    debugPrint(
      "Purchase payload:\n${const JsonEncoder.withIndent('  ').convert(payload)}",
    );
  }

  void dispose() {
    _subscription.cancel();
  }
}
