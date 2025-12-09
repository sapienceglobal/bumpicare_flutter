import 'package:bumpicare/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:bumpicare/providers/cart_provider.dart';
import 'package:bumpicare/screens/address/address_list_screen.dart';
import 'package:bumpicare/services/api_service.dart';
import 'package:bumpicare/services/razorpay_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  late AuthProvider auth;
  late Map<String, dynamic>? user;
  late List<dynamic> addressList;
  late Map<String, dynamic>? selectedAddress;
  String paymentMethod = "cod"; // "cod" or "razorpay"
  double deliveryCharge = 0.0;
  final TextEditingController addressCtrl = TextEditingController();
  final TextEditingController noteCtrl = TextEditingController();
  final TextEditingController cardNumberCtrl = TextEditingController();
  final TextEditingController cardNameCtrl = TextEditingController();
  final TextEditingController cardCVVCtrl = TextEditingController();
  final TextEditingController cardExpiryCtrl = TextEditingController();

  final RazorpayService _razorpayService = RazorpayService();

  late List<dynamic> items = [];
  double totalPrice = 0.0;

  @override
  void initState() {
    super.initState();
    _razorpayService.init(
      onPaymentSuccess: _handlePaymentSuccess,
      onPaymentError: _handlePaymentError,
      onExternalWallet: _handleExternalWallet,
    );
    auth = Provider.of<AuthProvider>(context, listen: false);
    user = auth.user;

    if (user != null && user!['address'] != null) {
      addressList = user!['address'] as List;
      selectedAddress = addressList.firstWhere(
        (addr) => addr['selected'] == true,
        orElse: () => addressList[0],
      );
      addressCtrl.text =
          "${selectedAddress!['addressLine']}, ${selectedAddress!['city']}, ${selectedAddress!['state']} - ${selectedAddress!['pincode']}";
    }
  }

  @override
  void dispose() {
    addressCtrl.dispose();
    noteCtrl.dispose();
    cardNumberCtrl.dispose();
    cardNameCtrl.dispose();
    cardCVVCtrl.dispose();
    cardExpiryCtrl.dispose();
    _razorpay_serviceDispose();
    super.dispose();
  }

  void _razorpay_serviceDispose() {
    try {
      _razorpayService.dispose();
    } catch (_) {}
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Payment Successful ✅: ${response.paymentId}")),
    );

    final cartProv = Provider.of<CartProvider>(context, listen: false);
    final verifyRes = await ApiService().verifyPayment(
      isCart: true,
      razorpayOrderId: response.orderId ?? '',
      razorpayPaymentId: response.paymentId ?? '',
      razorpaySignature: response.signature ?? '',
      address:selectedAddress , //addressCtrl.text
      note: noteCtrl.text, //addressCtrl.text
    );

    if (verifyRes.data["success"] == true) {
      await cartProv.fetchCart();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Order placed successfully ✅")),
      );
      Navigator.pushNamed(context, '/orders');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Payment verification failed ❌")),
      );
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Payment Failed ❌")));
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("External Wallet Selected: ${response.walletName}"),
      ),
    );
  }

  void placeOrderCOD() async {
    if (addressCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select delivery address")),
      );
      return;
    }
    final cartProv = Provider.of<CartProvider>(context, listen: false);
    try {
      final api = ApiService();
      final res = await api.createCartOrder(
        address: selectedAddress,
        note: noteCtrl.text,
      );

      if (res.statusCode == 200 && res.data["success"] == true) {
        await cartProv.fetchCart();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Order placed successfully ✅")),
        );
        Navigator.pushNamed(context, '/orders');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.data["message"] ?? "Failed to place order"),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _startRazorpayCheckout(double amount) async {
    try {
      // Backend se Razorpay order create kar rahe ho
      final res = await ApiService().createRazorpayOrder(amount: amount);

      if (res.statusCode == 200 && res.data["success"] == true) {
        final orderData = res.data["data"];
        final orderId = orderData["razorpayOrderId"];

        _razorpayService.openCheckout(
          amount: amount,
          name: "Bumpicare",
          contact: "9999999999",
          email: "user@example.com",
          razorpayKey: dotenv.env['RAZORPAY_KEY_ID'] ?? '',
          orderId: orderId,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res.data["message"] ?? "Failed to create Razorpay order",
            ),
          ),
        );
      }
    } catch (e) {
      print("❌ Razorpay order cart error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error creating Razorpay order")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final args =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>? ??
        {};
    items = args["items"] ?? [];
    totalPrice = (args["totalPrice"] ?? 0.0).toDouble();

    final payable = totalPrice + deliveryCharge;

    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;

    final addressList = user != null && user['address'] != null
        ? user['address'] as List
        : [];

    final selectedAddress = addressList.isNotEmpty
        ? addressList.firstWhere(
            (addr) => addr['selected'] == true,
            orElse: () => addressList[0],
          )
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout'), elevation: 0),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            children: [
              // --- Order Summary Section ---
              if (items.isNotEmpty) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.white,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Order Summary",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListView.builder(
                        itemCount: items.length,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final product = item["product"];
                          final qty = item["quantity"];
                          final price = (product["price"] ?? 0) * qty;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade200),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    product["images"] != null &&
                                            product["images"].isNotEmpty
                                        ? product["images"][0]
                                        : "https://via.placeholder.com/60",
                                    width: 60,
                                    height: 60,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        product["name"] ?? "Product",
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text("Qty: $qty"),
                                      const SizedBox(height: 4),
                                      Text(
                                        "₹${price.toStringAsFixed(0)}",
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Subtotal",
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text("₹${totalPrice.toStringAsFixed(0)}"),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Delivery",
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            deliveryCharge == 0 ? "Free" : "₹$deliveryCharge",
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Total",
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            "₹${(totalPrice + deliveryCharge).toStringAsFixed(0)}",
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 15),

              // --- Address card ( Address) ---
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.white,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ---------- Header ----------
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 18,
                                color: Colors.black87,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                addressList.isEmpty
                                    ? "No Address Added"
                                    : "Delivery Address",
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () async {
                                  final selected = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const AddressListScreen(
                                        fromCheckout: true,
                                      ),
                                    ),
                                  );
                                  if (selected != null && mounted) {
                                    setState(() {});
                                  }
                                },
                                child: Text(
                                  addressList.isEmpty ? "Add" : "Edit",
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // ---------- Address Info ----------
                          if (addressList.isEmpty)
                            const Text(
                              "Please select or add an address.",
                              style: TextStyle(color: Colors.grey),
                            )
                          else ...[
                            Row(
                              children: [
                                const Icon(
                                  Icons.person_outline,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    selectedAddress?['fullName'] ?? '',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.phone_in_talk_outlined,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    selectedAddress?['phone'] ?? '',
                                    style: const TextStyle(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    "${selectedAddress?['addressLine']}, ${selectedAddress?['city']}, ${selectedAddress?['state']}, ${selectedAddress?['pincode']}",
                                    style: const TextStyle(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 10),

                          // ---------- Note Field ----------
                          TextField(
                            controller: noteCtrl,
                            decoration: InputDecoration(
                              hintText: "Additional Note",
                              filled: true,
                              fillColor: Colors.yellow.shade50,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            maxLines: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 15),
              // --- Payment Method Card (styled like image) ---
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.white,
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Payment Method",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // COD option
                    InkWell(
                      onTap: () => setState(() => paymentMethod = "cod"),
                      child: Row(
                        children: [
                          Radio<String>(
                            value: "cod",
                            groupValue: paymentMethod,
                            onChanged: (v) =>
                                setState(() => paymentMethod = v!),
                          ),
                          const SizedBox(width: 6),
                          const Expanded(child: Text("Cash on Delivery")),
                          Text(
                            "₹${(totalPrice).toStringAsFixed(0)}",
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Razorpay option
                    InkWell(
                      onTap: () => setState(() => paymentMethod = "razorpay"),
                      child: Row(
                        children: [
                          Radio<String>(
                            value: "razorpay",
                            groupValue: paymentMethod,
                            onChanged: (v) =>
                                setState(() => paymentMethod = v!),
                          ),
                          const SizedBox(width: 6),
                          const Expanded(child: Text("Online Payment")),
                          Text(
                            "₹${(totalPrice).toStringAsFixed(0)}",
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // If you want to show card input UI (visual only), show fields (not used for Razorpay here)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      child: Column(
                        children: [
                          TextField(
                            controller: cardNumberCtrl,
                            decoration: const InputDecoration(
                              hintText: "Card Number",
                              prefixIcon: Icon(Icons.credit_card_outlined),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: cardNameCtrl,
                            decoration: const InputDecoration(
                              hintText: "Full Name",
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: cardCVVCtrl,
                                  decoration: const InputDecoration(
                                    hintText: "CVV",
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: cardExpiryCtrl,
                                  decoration: const InputDecoration(
                                    hintText: "Expiry",
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // --- Amount to be Paid & Pay Button (sticky style) ---
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Amount to be Paid",
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          "₹${payable.toStringAsFixed(0)}",
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (addressCtrl.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "Please select a delivery address",
                                ),
                              ),
                            );
                            return;
                          }

                          if (paymentMethod == "razorpay") {
                            await _startRazorpayCheckout(payable);
                          } else {
                            // COD
                            placeOrderCOD();
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(
                            0xFF06A096,
                          ), // primary color
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          paymentMethod == "razorpay"
                              ? "Pay ₹${payable.toStringAsFixed(0)}"
                              : "Place Order (COD)",
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
