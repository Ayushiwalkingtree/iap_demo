import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'purchase_service.dart';

class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  final PurchaseService purchaseService = PurchaseService();

  List<ProductDetails> products = [];

  String paymentStatus = "Not Purchased";

  @override
  void initState() {
    super.initState();

    loadProducts();

    purchaseService.listenPurchase((status, productId) {

      setState(() {

        if (status == "success") {
          paymentStatus = "Payment Successful ✅";
        } else if (status == "failed") {
          paymentStatus = "Payment Failed ❌";
        } else if (status == "pending") {
          paymentStatus = "Processing Payment ⏳";
        } else if (status == "cancelled") {
          paymentStatus = "Payment Cancelled 🚫";
        }

      });

    });

    // 🔥 important (restore case)
    InAppPurchase.instance.restorePurchases();
  }

  loadProducts() async {
    final items = await purchaseService.fetchProducts();
    setState(() {
      products = items;
    });
  }

  @override
  void dispose() {
    purchaseService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(title: Text("IAP Demo")),

      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            Text(
              paymentStatus,
              style: TextStyle(fontSize: 18),
            ),

            SizedBox(height: 20),

            products.isEmpty
                ? CircularProgressIndicator()
                : Column(
                    children: products.map((product) {
                      return ElevatedButton(
                        onPressed: () {
                          purchaseService.buy(product);
                        },
                        child: Text("Buy ${product.title}"),
                      );
                    }).toList(),
                  )
          ],
        ),
      ),
    );
  }
}