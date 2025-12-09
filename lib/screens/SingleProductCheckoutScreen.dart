// screens/single_product_checkout_screen.dart

import 'package:bumpicare/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:bumpicare/screens/address/address_list_screen.dart';
import 'package:bumpicare/services/api_service.dart';
import 'package:bumpicare/services/razorpay_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../widgets/coupon_bottom_sheet.dart';

class SingleProductCheckoutScreen extends StatefulWidget {
  const SingleProductCheckoutScreen({super.key});

  @override
  State<SingleProductCheckoutScreen> createState() =>
      _SingleProductCheckoutScreenState();
}

class _SingleProductCheckoutScreenState
    extends State<SingleProductCheckoutScreen> {
  late AuthProvider auth;
  late Map<String, dynamic>? user;
  late List<dynamic> addressList;
  late Map<String, dynamic>? selectedAddress;

  String paymentMethod = "cod";
  final TextEditingController addressCtrl = TextEditingController();
  final TextEditingController noteCtrl = TextEditingController();
  final RazorpayService _razorpayService = RazorpayService();

  int quantity = 1;
  late dynamic product;

  // ✅ Coupon State
  String? appliedCouponCode;
  double couponDiscount = 0.0;
  Map<String, dynamic>? couponDetails;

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
      selectedAddress = auth.selectedAddress;
      if (selectedAddress != null) {
        addressCtrl.text =
            "${selectedAddress!['addressLine']}, ${selectedAddress!['city']}, ${selectedAddress!['state']} - ${selectedAddress!['pincode']}";
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    addressCtrl.dispose();
    noteCtrl.dispose();
    _razorpayService.dispose();
    super.dispose();
  }

  // ✅ Apply Coupon Method
  Future<void> _applyCoupon(String code) async {
    try {
      final subtotal = _calculateSubtotal();
      final res = await ApiService().applyCoupon(code, subtotal);

      if (res.statusCode == 200 && res.data['success'] == true) {
        final data = res.data['data'];
        setState(() {
          appliedCouponCode = data['couponCode'];
          couponDiscount = (data['discountAmount'] ?? 0).toDouble();
          couponDetails = data;
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Coupon applied successfully! 🎉'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.data['message'] ?? 'Failed to apply coupon'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error applying coupon'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ✅ Remove Coupon Method
  void _removeCoupon() {
    setState(() {
      appliedCouponCode = null;
      couponDiscount = 0.0;
      couponDetails = null;
    });
  }

  // ✅ Calculate Subtotal
  double _calculateSubtotal() {
    return product.price.toDouble() * quantity;
  }

  // ✅ Calculate Final Amount (after coupon)
  double _calculateFinalAmount() {
    return _calculateSubtotal() - couponDiscount;
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Payment Successful ✅: ${response.paymentId}")),
    );

    final verifyRes = await ApiService().verifyPayment(
      isCart: false,
      razorpayOrderId: response.orderId ?? '',
      razorpayPaymentId: response.paymentId ?? '',
      razorpaySignature: response.signature ?? '',
      productId: product.id,
      quantity: quantity,
      address: selectedAddress,
      note: noteCtrl.text,
    );

    if (verifyRes.data["success"] == true) {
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
      SnackBar(content: Text("External Wallet: ${response.walletName}")),
    );
  }

  Future<void> _startRazorpayCheckout(double amount) async {
    try {
      final res = await ApiService().createRazorpayOrder(amount: amount);

      if (res.statusCode == 200 && res.data["success"] == true) {
        final orderData = res.data["data"];
        final orderId = orderData["razorpayOrderId"];

        _razorpayService.openCheckout(
          amount: amount,
          name: product.name ?? "Product",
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
      print("❌ Razorpay order creation error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error creating Razorpay order")),
      );
    }
  }

  // COD place
  void placeOrderCOD(Map<String, dynamic> orderData) async {
    if (addressCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select delivery address")),
      );
      return;
    }

    try {
      final api = ApiService();
      final res = await api.createSingleOrder(
        productId: orderData["product"].id,
        quantity: orderData["quantity"],
        address: selectedAddress,
        note: noteCtrl.text,
      );

      if (res.statusCode == 200 && res.data["success"] == true) {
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

  @override
  Widget build(BuildContext context) {
    final authWatch = Provider.of<AuthProvider>(context);
    selectedAddress = authWatch.selectedAddress;
    addressList = authWatch.user?['address'] ?? [];

    final args =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>? ??
        {};
    product = args["product"];

    double price = product.price.toDouble();
    final image = product.images.isNotEmpty
        ? product.images[0]
        : 'https://via.placeholder.com/150';

    final subtotal = _calculateSubtotal();
    final finalAmount = _calculateFinalAmount();

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout'), elevation: 0),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            children: [
              // order summary
              const Text(
                'Order Summary',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    image,
                    width: 70,
                    height: 70,
                    fit: BoxFit.cover,
                  ),
                ),
                title: Text(
                  product.name ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('₹${price.toStringAsFixed(0)}'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            if (quantity > 1) {
                              setState(() {
                                quantity--;
                                // ✅ Recalculate coupon if applied
                                if (appliedCouponCode != null) {
                                  _applyCoupon(appliedCouponCode!);
                                }
                              });
                            }
                          },
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text('$quantity', style: const TextStyle(fontSize: 16)),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              quantity++;
                              // ✅ Recalculate coupon if applied
                              if (appliedCouponCode != null) {
                                _applyCoupon(appliedCouponCode!);
                              }
                            });
                          },
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ],
                ),
                trailing: Text(
                  '₹${subtotal.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ),

              const Divider(),
              const SizedBox(height: 8),

              // ✅ COUPON SECTION
              _buildCouponSection(),

              const SizedBox(height: 16),

              // address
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

              const SizedBox(height: 16),

              // payment methods
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                  color: Colors.white,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Payment Method',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Radio(
                          value: "cod",
                          groupValue: paymentMethod,
                          onChanged: (v) =>
                              setState(() => paymentMethod = v as String),
                        ),
                        const SizedBox(width: 6),
                        const Expanded(child: Text('Cash on Delivery')),
                        Text(
                          '₹${finalAmount.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Radio(
                          value: "razorpay",
                          groupValue: paymentMethod,
                          onChanged: (v) =>
                              setState(() => paymentMethod = v as String),
                        ),
                        const SizedBox(width: 6),
                        const Expanded(child: Text('Online Payment')),
                        Text(
                          '₹${finalAmount.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ✅ PRICE BREAKDOWN
              _buildPriceBreakdown(subtotal, finalAmount),

              const SizedBox(height: 12),

              // pay button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () async {
                    if (addressCtrl.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Please select a delivery address"),
                        ),
                      );
                      return;
                    }

                    if (paymentMethod == "razorpay") {
                      await _startRazorpayCheckout(finalAmount);
                    } else {
                      placeOrderCOD({"product": product, "quantity": quantity});
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF06A096),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    paymentMethod == "razorpay"
                        ? "Pay ₹${finalAmount.toStringAsFixed(0)}"
                        : "Place Order (COD)",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ Coupon Section Widget
  // In _buildCouponSection() method, update showModalBottomSheet call:
  // ✅ Coupon Section Widget
  Widget _buildCouponSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: appliedCouponCode == null
          ? InkWell(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => CouponBottomSheet(
                    customTotal: _calculateSubtotal(),
                    onApplyCouponCallback: _applyCoupon,
                  ),
                );
              },
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.local_offer,
                      color: Colors.green.shade700,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Apply Coupon',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Get amazing discounts',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            )
          : Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.shade700,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appliedCouponCode!,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.green,
                        ),
                      ),
                      Text(
                        'You saved ₹${couponDiscount.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _removeCoupon,
                  child: const Text(
                    'Remove',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
    );
  }

  // ✅ Price Breakdown Widget
  Widget _buildPriceBreakdown(double subtotal, double finalAmount) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Subtotal', style: TextStyle(fontSize: 14)),
              Text(
                '₹${subtotal.toStringAsFixed(0)}',
                style: const TextStyle(fontSize: 14),
              ),
            ],
          ),
          if (couponDiscount > 0) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Coupon Discount',
                  style: TextStyle(fontSize: 14, color: Colors.green),
                ),
                Text(
                  '- ₹${couponDiscount.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Amount to be Paid',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
              Text(
                '₹${finalAmount.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
