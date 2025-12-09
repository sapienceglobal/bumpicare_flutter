// widgets/coupon_bottom_sheet_single.dart

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/coupon.dart';

class CouponBottomSheetSingle extends StatefulWidget {
  final double currentTotal;
  final Function(String) onApplyCoupon;

  const CouponBottomSheetSingle({
    super.key,
    required this.currentTotal,
    required this.onApplyCoupon,
  });

  @override
  State<CouponBottomSheetSingle> createState() =>
      _CouponBottomSheetSingleState();
}

class _CouponBottomSheetSingleState extends State<CouponBottomSheetSingle> {
  final TextEditingController _couponController = TextEditingController();
  final ApiService api = ApiService();

  List<Coupon> availableCoupons = [];
  bool loading = false;
  String? errorMessage;
  bool applying = false;

  @override
  void initState() {
    super.initState();
    _fetchCoupons();
  }

  Future<void> _fetchCoupons() async {
    setState(() => loading = true);
    try {
      final res = await api.getActiveCoupons();
      if (res.statusCode == 200 && res.data['success'] == true) {
        final list = (res.data['data'] ?? []) as List;
        setState(() {
          availableCoupons = list.map((e) => Coupon.fromJson(e)).toList();
        });
      }
    } catch (e) {
      print('Error fetching coupons: $e');
    } finally {
      setState(() => loading = false);
    }
  }

  void _applyCoupon(String code) async {
    if (code.isEmpty) {
      setState(() => errorMessage = 'Please enter a coupon code');
      return;
    }

    setState(() {
      applying = true;
      errorMessage = null;
    });

    // Call parent callback
    widget.onApplyCoupon(code.toUpperCase());

    setState(() => applying = false);

    // Close bottom sheet
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                const Text(
                  'Apply Coupon',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Coupon Input
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _couponController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: 'Enter Coupon Code',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    suffixIcon: applying
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : TextButton(
                            onPressed: () =>
                                _applyCoupon(_couponController.text),
                            child: const Text('APPLY'),
                          ),
                  ),
                  onSubmitted: _applyCoupon,
                ),
                if (errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),

          // Available Coupons List
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  'Available Coupons',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : availableCoupons.isEmpty
                ? const Center(child: Text('No coupons available'))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: availableCoupons.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final coupon = availableCoupons[i];
                      final canApply =
                          widget.currentTotal >= coupon.minOrderValue;

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: canApply
                                ? [Colors.green.shade50, Colors.green.shade100]
                                : [Colors.grey.shade100, Colors.grey.shade200],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: canApply
                                ? Colors.green.shade300
                                : Colors.grey.shade300,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: canApply
                                        ? Colors.green
                                        : Colors.grey,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    coupon.code,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade400,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    coupon.discountText,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                if (canApply)
                                  TextButton(
                                    onPressed: applying
                                        ? null
                                        : () => _applyCoupon(coupon.code),
                                    child: const Text('APPLY'),
                                  )
                                else
                                  Text(
                                    'Min ₹${coupon.minOrderValue.toInt()}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              coupon.description,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time,
                                  size: 12,
                                  color: Colors.grey.shade600,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  coupon.validUntil,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                            if (!canApply)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  'Add ₹${(coupon.minOrderValue - widget.currentTotal).toStringAsFixed(0)} more to apply',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.red,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }
}
