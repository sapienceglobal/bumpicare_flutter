import 'package:flutter/material.dart';

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.teal.shade700,
        title: const Text(
          "Go Premium",
          style: TextStyle(color: Colors.white),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADING
            const Text(
              "Choose Your Subscription",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 12),

            // BENEFITS
            _benefitItem(Icons.local_shipping, "Free Delivery on all orders"),
            _benefitItem(Icons.flash_on, "Fast Delivery Priority"),
            _benefitItem(Icons.verified, "Exclusive Members-Only Products"),
            _benefitItem(Icons.percent, "Special Discounts & Offers"),
            _benefitItem(Icons.support_agent, "Premium Customer Support"),

            const SizedBox(height: 20),

            // PLANS
            _planCard(
              context,
              title: "1 Month Plan",
              price: "₹79",
              selectedColor: Colors.orangeAccent,
            ),

            _planCard(
              context,
              title: "3 Month Plan",
              price: "₹199",
              selectedColor: Colors.green,
            ),

            _planCard(
              context,
              title: "12 Month Plan",
              price: "₹499",
              selectedColor: Colors.blue,
            ),
          ],
        ),
      ),
    );
  }

  // BENEFIT TILE
  Widget _benefitItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: Colors.teal, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          )
        ],
      ),
    );
  }

  // PLAN CARD UI
  Widget _planCard(
    BuildContext context, {
    required String title,
    required String price,
    required Color selectedColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: selectedColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.08),
            blurRadius: 8,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style:
                const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          Text(
            price,
            style: TextStyle(
              fontSize: 22,
              color: selectedColor,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: selectedColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () {
                Navigator.pushNamed(context, '/subscriptionPayment', arguments: {
                  "plan": title,
                  "amount": price,
                });
              },
              child: const Text(
                "Subscribe Now",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
