import 'package:razorpay_flutter/razorpay_flutter.dart';

class RazorpayService {
  late Razorpay _razorpay;

  void init({
    required Function(PaymentSuccessResponse) onPaymentSuccess,
    required Function(PaymentFailureResponse) onPaymentError,
    required Function(ExternalWalletResponse) onExternalWallet,
  }) {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, onPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, onExternalWallet);
  }

void openCheckout({
  required double amount,
  required String name,
  required String contact,
  required String email,
  required String razorpayKey,
  required String orderId,
}) {
  var options = {
    'key': razorpayKey,
    'amount': (amount * 100).toInt(),
    'name': name,
    'order_id': orderId, // 👈 backend se mila order id
    'prefill': {'contact': contact, 'email': email},
    'theme': {'color': '#008080'}
  };

  _razorpay.open(options);
}


  void dispose() {
    _razorpay.clear();
  }
}
