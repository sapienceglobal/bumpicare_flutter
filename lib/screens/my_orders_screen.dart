import 'package:flutter/material.dart';
import 'package:bumpicare/models/orders.dart';
import '../services/api_service.dart';
import 'package:bumpicare/widgets/cancel_order_dialog.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen>
    with SingleTickerProviderStateMixin {
  final ApiService api = ApiService();
  bool loading = true;
  String? error;
  List<Order> orders = [];
  String selectedFilter = 'All';
  late TabController _tabController;

  final List<String> filters = ['All', 'Processing', 'Shipped', 'Delivered', 'Cancelled'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: filters.length, vsync: this);
    fetchOrders();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> fetchOrders() async {
    try {
      final res = await api.getMyOrders();
      if (res.statusCode == 200 && res.data["success"] == true) {
        final List data = res.data["data"] ?? [];
        if (mounted) {
          setState(() {
            orders = data.map((e) => Order.fromJson(e)).toList();
            loading = false;
            error = null;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            error = res.data["message"] ?? "Failed to fetch orders";
            loading = false;
          });
        }
      }
    } catch (e, st) {
      print("❌ fetchOrders error: $e\n$st");
      if (mounted) {
        setState(() {
          error = "Something went wrong. Please try again later.";
          loading = false;
        });
      }
    }
  }

  Future<void> cancelOrder(String orderId) async {
    try {
      final res = await api.cancelOrder(orderId);
      if (!mounted) return;

      if (res.statusCode == 200 && res.data["success"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("✅ Order cancelled successfully"),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        fetchOrders();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.data["message"] ?? "Failed to cancel order"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      print(e);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Error cancelling order"),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  List<Order> getFilteredOrders() {
    if (selectedFilter == 'All') return orders;
    return orders.where((o) => o.status == selectedFilter).toList();
  }

  Widget buildStatusTracker(String status) {
    final steps = ["Processing", "Shipped", "Delivered"];
    int activeStep = steps.indexOf(status);
    if (activeStep == -1) activeStep = 0;

    return Column(
      children: [
        // Status Labels
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: steps.map((s) {
            final isDone = steps.indexOf(s) <= activeStep;
            return Expanded(
              child: Text(
                s,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: isDone ? const Color(0xFF06A096) : Colors.grey,
                  fontWeight: isDone ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        // Progress Bar with Circles
        Row(
          children: List.generate(steps.length * 2 - 1, (index) {
            if (index % 2 == 0) {
              // Circle
              final stepIndex = index ~/ 2;
              final isDone = stepIndex <= activeStep;
              return Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDone ? const Color(0xFF06A096) : Colors.grey.shade300,
                  border: Border.all(
                    color: isDone ? const Color(0xFF06A096) : Colors.grey.shade400,
                    width: 2,
                  ),
                ),
                child: isDone
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              );
            } else {
              // Line
              final stepIndex = index ~/ 2;
              final isDone = stepIndex < activeStep;
              return Expanded(
                child: Container(
                  height: 2,
                  color: isDone ? const Color(0xFF06A096) : Colors.grey.shade300,
                ),
              );
            }
          }),
        ),
      ],
    );
  }

  Widget buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_bag_outlined, size: 100, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            selectedFilter == 'All' ? 'No orders yet' : 'No $selectedFilter orders',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start shopping to see your orders here',
            style: TextStyle(color: Colors.grey.shade500),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.shopping_cart),
            label: const Text('Start Shopping'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF06A096),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildShimmerLoading() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 20,
                  width: 150,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 16,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height: 14,
                            width: 100,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredOrders = getFilteredOrders();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          "My Orders",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: const Color(0xFF06A096),
              unselectedLabelColor: Colors.grey,
              indicatorColor: const Color(0xFF06A096),
              indicatorWeight: 3,
              labelStyle: const TextStyle(fontWeight: FontWeight.w600),
              onTap: (index) {
                setState(() => selectedFilter = filters[index]);
              },
              tabs: filters.map((filter) => Tab(text: filter)).toList(),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: loading
            ? buildShimmerLoading()
            : error != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, size: 80, color: Colors.red.shade300),
                        const SizedBox(height: 16),
                        Text(
                          error!,
                          style: const TextStyle(fontSize: 16, color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              loading = true;
                              error = null;
                            });
                            fetchOrders();
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF06A096),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  )
                : filteredOrders.isEmpty
                    ? buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: fetchOrders,
                        color: const Color(0xFF06A096),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredOrders.length,
                          itemBuilder: (context, index) {
                            final order = filteredOrders[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 2,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Header
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              "Order #${order.id.substring(0, 8).toUpperCase()}",
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              order.createdAt
                                                  .toLocal()
                                                  .toString()
                                                  .split('.')[0],
                                              style: TextStyle(
                                                color: Colors.grey.shade600,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: order.status == "Delivered"
                                                ? Colors.green.shade50
                                                : order.status == "Cancelled"
                                                    ? Colors.red.shade50
                                                    : order.status == "Shipped"
                                                        ? Colors.purple.shade50
                                                        : Colors.blue.shade50,
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(
                                              color: order.status == "Delivered"
                                                  ? Colors.green
                                                  : order.status == "Cancelled"
                                                      ? Colors.red
                                                      : order.status == "Shipped"
                                                          ? Colors.purple
                                                          : Colors.blue,
                                            ),
                                          ),
                                          child: Text(
                                            order.status,
                                            style: TextStyle(
                                              color: order.status == "Delivered"
                                                  ? Colors.green.shade700
                                                  : order.status == "Cancelled"
                                                      ? Colors.red.shade700
                                                      : order.status == "Shipped"
                                                          ? Colors.purple.shade700
                                                          : Colors.blue.shade700,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),

                                    // Items
                                    ...order.items.map((item) {
                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 12),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade50,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          children: [
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(8),
                                              child: Image.network(
                                                item.image,
                                                width: 60,
                                                height: 60,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) => Container(
                                                  width: 60,
                                                  height: 60,
                                                  color: Colors.grey.shade200,
                                                  child: const Icon(Icons.image_not_supported),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.name,
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 14,
                                                    ),
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    "Qty: ${item.quantity}",
                                                    style: TextStyle(
                                                      color: Colors.grey.shade600,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              "₹${item.price}",
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                color: Color(0xFFF88E0F),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),

                                    const Divider(height: 24),

                                    // Status Tracker
                                    if (order.status != "Cancelled")
                                      Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        child: buildStatusTracker(order.status),
                                      ),

                                    const SizedBox(height: 12),

                                    // Total & Payment
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF06A096).withOpacity(0.05),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Column(
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text(
                                                "Total Amount",
                                                style: TextStyle(fontWeight: FontWeight.w600),
                                              ),
                                              Text(
                                                "₹${order.totalAmount.toStringAsFixed(0)}",
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 18,
                                                  color: Color(0xFF06A096),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "Payment: ${order.paymentMethod}",
                                                style: TextStyle(
                                                  color: Colors.grey.shade600,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: order.paymentStatus == "Paid"
                                                      ? Colors.green.shade100
                                                      : Colors.orange.shade100,
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  order.paymentStatus,
                                                  style: TextStyle(
                                                    color: order.paymentStatus == "Paid"
                                                        ? Colors.green.shade700
                                                        : Colors.orange.shade700,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 16),

                                    // Action Buttons
                                    if (order.status == "Processing")
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          onPressed: () {
                                            showCancelOrderDialog(
                                              context: context,
                                              onConfirm: () async {
                                                await cancelOrder(order.id);
                                              },
                                            );
                                          },
                                          icon: const Icon(Icons.cancel_outlined),
                                          label: const Text("Cancel Order"),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.red,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                          ),
                                        ),
                                      )
                                    else if (order.status == "Delivered")
                                      Row(
                                        children: [
                                          const Icon(Icons.check_circle, color: Colors.green),
                                          const SizedBox(width: 8),
                                          const Expanded(
                                            child: Text(
                                              "Delivered successfully 🎉",
                                              style: TextStyle(
                                                color: Colors.green,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    else if (order.status == "Cancelled")
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(Icons.cancel, color: Colors.red),
                                              const SizedBox(width: 8),
                                              const Text(
                                                "Order cancelled",
                                                style: TextStyle(
                                                  color: Colors.red,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (order.paymentStatus.contains("Refund"))
                                            Padding(
                                              padding: const EdgeInsets.only(top: 8),
                                              child: Container(
                                                padding: const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: Colors.orange.shade50,
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.info_outline,
                                                      size: 16,
                                                      color: Colors.orange,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        "Refund Status: ${order.refundStatus ?? 'Processing...'}",
                                                        style: TextStyle(
                                                          color: Colors.orange.shade800,
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.w500,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
      ),
    );
  }
}