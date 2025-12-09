import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';
import '../widgets/review_bottom_sheet.dart';
import '../widgets/review_widgets.dart';

Color hexToColor(String hex) {
  hex = hex.replaceAll('#', '');
  if (hex.length == 6) hex = 'FF$hex';
  return Color(int.parse(hex, radix: 16));
}

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final ApiService api = ApiService();
  Product? product;
  bool loading = false;
  int currentImage = 0;
  int quantity = 1;
  String? selectedColor;
  String? selectedSize;

  final Color primaryColor = const Color(0xFF06A096);
  final Color accentColor = const Color(0xFFF88E0F);

  // sample colors & sizes for UI (since variants come from backend, keep UI-ready)
  late PageController _pageController;
  List<Color> availableColors = [];
  List<String> availableSizes = [];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: currentImage);
    fetch();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> fetch() async {
    setState(() => loading = true);
    try {
      final res = await api.getProduct(widget.productId);

      final data = res.data;

      if (data['success'] == true && data['data'] != null) {
        product = Product.fromJson(data['data']);

        if (product != null) {
          // Set current image
          if (product!.images.isNotEmpty) {
            currentImage = 0;
            _pageController = PageController(initialPage: currentImage);
          }

          // Get sizes & colors from backend
          availableSizes = List<String>.from(product!.sizes);
          availableColors = product!.colors.map<Color>((hex) {
            try {
              return hexToColor(hex);
            } catch (_) {
              return const Color(0xFF06A096);
            }
          }).toList();

          // ✅ SAFE defaults - check if lists are not empty before accessing .first
          selectedSize = availableSizes.isNotEmpty
              ? availableSizes.first
              : null;
          selectedColor = product!.colors.isNotEmpty
              ? product!.colors.first
              : null;
        }
      } else {
        product = null;
      }
    } catch (e, stackTrace) {
      print("❌❌❌ Product fetch error: $e");
      print("Stack trace: $stackTrace");
      product = null;
    } finally {
      setState(() => loading = false);
    }

    // Fetch cart and wishlist after loading product
    if (mounted) {
      Provider.of<CartProvider>(context, listen: false).fetchCart();
      Provider.of<WishlistProvider>(context, listen: false).fetchWishlist();
    }
  }

  Future<void> _showReviewBottomSheet({
    String? reviewId,
    int initialRating = 5,
    String initialComment = "",
  }) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ReviewBottomSheet(
        reviewId: reviewId,
        initialRating: initialRating,
        initialComment: initialComment,
        onSubmit: (rating, comment, images) async {
          try {
            if (reviewId == null) {
              // Add new review
              await api.addReview(product!.id, rating, comment, images);

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Review added successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            } else {
              // Update existing review
              await api.updateReview(reviewId, rating, comment);

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Review updated successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            }

            // Refresh the reviews section
            setState(() {});
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error: ${e.toString()}'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
    );
  }

  Future<void> _deleteReview(String reviewId) async {
    await api.deleteReview(reviewId);
    setState(() {});
  }

  Future<void> _showDeleteConfirmation(String reviewId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Review"),
        content: const Text("Are you sure you want to delete this review?"),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await api.deleteReview(reviewId);
        setState(() {});

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Review deleted successfully!'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _circleIcon(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.black87, size: 20),
      ),
    );
  }

  Widget specRow(String title, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value),
        ],
      ),
    );
  }

  void openReviewSheet(
    BuildContext context, {
    int initialRating = 0,
    String initialComment = "",
    String? reviewId,
    onSubmit,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReviewBottomSheet(
        reviewId: reviewId,
        initialRating: initialRating,
        initialComment: initialComment,
        onSubmit: onSubmit,
      ),
    );
  }

  Widget _smallThumb(String url, int index) {
    final bool active = index == currentImage;
    return GestureDetector(
      onTap: () => setState(() => currentImage = index),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? accentColor : Colors.transparent,
            width: 2,
          ),
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.network(
            url,
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) {
              return Container(
                width: 56,
                height: 56,
                color: Colors.grey.shade200,
                child: const Icon(Icons.image),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _iconInfo(IconData icon, String title, String subtitle) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: primaryColor),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        Text(
          subtitle,
          style: const TextStyle(color: Colors.grey, fontSize: 12),
        ),
      ],
    );
  }

  // ✅ Fixed Shipping Info Widget (handles null dimensions)
  Widget _buildShippingInfo() {
    // Check if either weight or valid dimensions exist
    if (product!.weight == null &&
        (product!.dimensions == null || !product!.dimensions!.isValid)) {
      return const SizedBox.shrink(); // Don't show if no data
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.blue.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_shipping_outlined,
                  color: Colors.blue.shade700,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  "Shipping Info",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.blue.shade900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // ✅ Only show weight if exists
            if (product!.weight != null)
              Text(
                "Weight: ${(product!.weight! / 1000).toStringAsFixed(2)} kg",
                style: const TextStyle(fontSize: 13),
              ),
            // ✅ Only show dimensions if all values exist
            if (product!.dimensions != null && product!.dimensions!.isValid)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  "Dimensions: ${product!.dimensions!.length} × "
                  "${product!.dimensions!.width} × "
                  "${product!.dimensions!.height} "
                  "${product!.dimensions!.unit}",
                  style: const TextStyle(fontSize: 13),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ✅ Available Offers Section (with navigation to cart for coupon)
  Widget _buildAvailableOffers() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Available Offers",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () {
              // ✅ First add to cart, then navigate
              final cartProv = Provider.of<CartProvider>(
                context,
                listen: false,
              );

              // Check if already in cart
              final inCart = cartProv.items.any(
                (i) =>
                    (i['product']['_id'] ?? i['product']['id']) == product!.id,
              );

              if (!inCart) {
                // Add to cart first
                cartProv.addToCart(product!.id, quantity: quantity);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Added to cart! Apply coupon now.'),
                    backgroundColor: Colors.green,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 2),
                    action: SnackBarAction(
                      label: 'View Cart',
                      textColor: Colors.white,
                      onPressed: () => Navigator.pushNamed(context, '/cart'),
                    ),
                  ),
                );
              }
 
              // Navigate to cart for coupon application
              Navigator.pushNamed(context, '/cart');
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade50, Colors.green.shade100],
                ),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade300),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.local_offer,
                      color: Colors.green.shade700,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Apply Coupons & Get Discounts",
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.green.shade900,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Tap to view available coupons in cart",
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: Colors.green.shade700,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartProv = Provider.of<CartProvider>(context);
    final wishProv = Provider.of<WishlistProvider>(context);

    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (product == null) {
      return const Scaffold(body: Center(child: Text('Product not found')));
    }

    final inCart = cartProv.items.any(
      (i) => (i['product']['_id'] ?? i['product']['id']) == product!.id,
    );
    final inWishlist = wishProv.contains(product!.id);

    // small UI helpers derived from product
    final displayPrice = product!.discountPrice != null
        ? product!.discountPrice!
        : product!.price;
    final oldPrice = product!.discountPrice != null ? product!.price : null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Product Details',
          style: TextStyle(color: Colors.black87),
        ),
        actions: [
          IconButton(
            icon: Icon(
              inWishlist ? Icons.favorite : Icons.favorite_border,
              color: inWishlist ? Colors.redAccent : Colors.black87,
            ),
            onPressed: () {
              if (inWishlist) {
                wishProv.remove(product!.id);
              } else {
                wishProv.add(product!.id);
              }
              setState(() {});
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.shopping_cart_outlined,
              color: Colors.black87,
            ),
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: fetch,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Top Image + Thumbnails
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        height: 300,
                        width: double.infinity,
                        child: PageView.builder(
                          itemCount: product!.images.length,
                          controller: _pageController,

                          onPageChanged: (i) =>
                              setState(() => currentImage = i),
                          itemBuilder: (_, i) {
                            return Image.network(
                              product!.images[i],
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.image, size: 60),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 64,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: product!.images.length,
                        padding: const EdgeInsets.only(left: 4, right: 4),
                        itemBuilder: (_, i) =>
                            _smallThumb(product!.images[i], i),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // --- Card-like details section
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.shade200,
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // title + rating row
                    Text(
                      product!.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    // Inside the first Container (product details card) - Product name ke baad:
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product!.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        // ✅ Featured Badge
                        if (product!.isFeatured)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.amber.shade400,
                                  Colors.orange.shade400,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.star, color: Colors.white, size: 14),
                                SizedBox(width: 4),
                                Text(
                                  "Featured",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Row(
                          children: List.generate(
                            5,
                            (i) => Icon(
                              i < product!.ratings.round()
                                  ? Icons.star
                                  : Icons.star_border,
                              color: Colors.amber,
                              size: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "(${product!.reviewsCount} reviews)",
                          style: const TextStyle(color: Colors.grey),
                        ),
                        const Spacer(),
                        // followers / store small text placeholder
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              product!.brand.isNotEmpty
                                  ? product!.brand
                                  : "Store",
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              product!.seller != null &&
                                      product!.seller!.isNotEmpty
                                  ? product!.seller!
                                  : "Store",
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // description small
                    Text(
                      product!.description.length > 120
                          ? "${product!.description.substring(0, 120)}..."
                          : product!.description,
                      style: const TextStyle(color: Colors.black87),
                    ),

                    const SizedBox(height: 12),

                    // price row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          "₹${displayPrice.toStringAsFixed(0)}",
                          style: TextStyle(
                            color: primaryColor,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (oldPrice != null)
                          Text(
                            "₹${oldPrice.toStringAsFixed(0)}",
                            style: const TextStyle(
                              color: Colors.grey,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // View product details expand link
                    GestureDetector(
                      onTap: () {
                        // scroll to specs / info — simple behaviour: show a bottom sheet or expand — keep minimal so functionality intact
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => _buildDetailsSheet(),
                        );
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ⭐ Low Stock Warning (Upar la diya)
                          if (product!.isLowStock)
                            Container(
                              margin: const EdgeInsets.only(top: 8, bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: Colors.orange.shade200,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: Colors.orange.shade700,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    "Only ${product!.stock} left in stock!",
                                    style: TextStyle(
                                      color: Colors.orange.shade900,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          Row(
                            children: [
                              Icon(Icons.info_outline, color: primaryColor),
                              const SizedBox(width: 8),

                              Text(
                                "View product details",
                                style: TextStyle(
                                  color: primaryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),

                              const Spacer(),

                              const Icon(
                                Icons.keyboard_arrow_down_outlined,
                                color: Colors.grey,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // --- Second part: Store check + Unit price + quantity + color + size selectors ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "Check Store",
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          "1.5K Follower",
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Unit Price + quantity selector
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Unit Price",
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                "₹${displayPrice.toStringAsFixed(0)}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (oldPrice != null)
                                Text(
                                  "₹${oldPrice.toStringAsFixed(0)}",
                                  style: const TextStyle(
                                    decoration: TextDecoration.lineThrough,
                                    color: Colors.grey,
                                  ),
                                ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        if (quantity > 1) {
                                          setState(() => quantity--);
                                        }
                                      },
                                      child: const Icon(Icons.remove, size: 18),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      quantity.toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () {
                                        if (quantity < product!.stock) {
                                          setState(() => quantity++);
                                        }
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: primaryColor,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.add,
                                          size: 18,
                                          color: Colors.white,
                                        ),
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

                    const SizedBox(height: 12),

                    // Select Color
                    if (availableColors.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      const Text(
                        "Select Color",
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: availableColors.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final color = entry.value;
                          final hex = product!
                              .colors[idx]; // keep hex string for comparison
                          final selected = selectedColor == hex;
                          return GestureDetector(
                            onTap: () => setState(() => selectedColor = hex),
                            child: Container(
                              margin: const EdgeInsets.only(right: 10),
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected
                                      ? primaryColor
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: CircleAvatar(
                                backgroundColor: color,
                                radius: 14,
                                child: selected
                                    ? const Icon(
                                        Icons.check,
                                        size: 16,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Select Size
                    const Text(
                      "Select Size",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: availableSizes.map((s) {
                        final sel = selectedSize == s;
                        return ChoiceChip(
                          label: Text(s),
                          selected: sel,
                          onSelected: (_) => setState(() => selectedSize = s),
                          selectedColor: Colors.green.shade50,
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                              color: sel ? primaryColor : Colors.grey.shade300,
                            ),
                          ),
                          labelStyle: TextStyle(
                            color: sel ? primaryColor : Colors.black87,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // --- View product details section (icons row)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _iconInfo(Icons.cached, "72 hours", "Replacement"),
                      _iconInfo(Icons.local_shipping, "Fast", "Delivery"),
                      _iconInfo(Icons.support_agent, "24/7", "Support"),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildShippingInfo(),
              const SizedBox(height: 16),

              // --- Expandable Info Sections
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: [
                    ListTile(
                      tileColor: Colors.grey.shade50,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      title: const Text("Size Guide"),
                      trailing: const Icon(Icons.keyboard_arrow_right_rounded),
                      onTap: () => showModalBottomSheet(
                        context: context,
                        builder: (_) => _sizeGuideSheet(),
                        isScrollControlled: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      tileColor: Colors.grey.shade50,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      title: const Text("Key Information's"),
                      trailing: const Icon(Icons.keyboard_arrow_right_rounded),
                      onTap: () => showModalBottomSheet(
                        context: context,
                        builder: (_) => _keyInfoSheet(),
                        isScrollControlled: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                      title: const Text("Info"),
                      children: [
                        Column(
                          children: [
                            specRow("Shelf Life", "24 Month"),
                            // Existing ExpansionTile("Info") ke andar add karo:
                            if (product!.returnPolicy != null) ...[
                              specRow(
                                "Return Policy",
                                product!.returnPolicy!.allowed
                                    ? "${product!.returnPolicy!.days} Days Return"
                                    : "No Return",
                              ),
                              if (product!.returnPolicy!.conditions != null &&
                                  product!.returnPolicy!.conditions!.isNotEmpty)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Colors.grey.shade200,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    product!.returnPolicy!.conditions!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                            ],
                            specRow("Packing Type", "Carton"),
                            specRow("Unit", "1 pack x 20"),
                            specRow("Made By", "Company"),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              _buildAvailableOffers(),
              const SizedBox(height: 16),

              // --- Reviews Section  ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Customer Reviews",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),

                    FutureBuilder(
                      future: api.getReviews(product!.id),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return buildShimmer(); // external widget
                        }

                        if (snapshot.hasError) {
                          return buildError(
                            snapshot.error.toString(),
                          ); // external widget
                        }

                        final data = snapshot.data?.data["data"] ?? [];

                        if (data.isEmpty) {
                          return buildEmpty(); // external widget
                        }

                        return Column(
                          children: data.map<Widget>((review) {
                            return buildReviewCard(
                              context,
                              review,
                              primaryColor,
                              () => setState(() {}), // ⭐ refresh callback
                            );
                          }).toList(),
                        );
                      },
                    ),

                    const SizedBox(height: 20),

                    ElevatedButton.icon(
                      icon: const Icon(
                        Icons.rate_review_outlined,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        openReviewSheet(
                          context,
                          onSubmit: (rating, comment, images) async {
                            await api.addReview(
                              product!.id,
                              rating,
                              comment,
                              images, // List<File>
                            );
                            setState(() {}); // refresh reviews
                          },
                        );
                      },

                      label: const Text("Write a Review"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 80), // spacing for bottom bar
            ],
          ),
        ),
      ),

      // bottom sticky buttons (kept same functionality)
      bottomNavigationBar: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  if (inCart) {
                    Navigator.pushNamed(context, '/cart');
                  } else {
                    cartProv.addToCart(
                      product!.id,
                      quantity: quantity,
                      selectedColor: selectedColor,
                      selectedSize: selectedSize,
                    );
                  }
                  setState(() {});
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: Text(
                  inCart ? 'Go to Cart' : 'Add to Cart',
                  style: TextStyle(color: primaryColor),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(
                    context,
                    '/buyNow',
                    arguments: {
                      "product": product,
                      "quantity": quantity,
                      "color": selectedColor,
                      "size": selectedSize,
                    },
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: const Text(
                  "Buy Now",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Bottom sheets for details ---
  Widget _buildDetailsSheet() {
    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          padding: const EdgeInsets.all(16),
          child: ListView(
            controller: controller,
            children: [
              Text(
                product!.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(product!.description),
              const SizedBox(height: 12),
              const Text(
                "Specifications",
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              specRow(
                "Brand",
                product!.brand.isNotEmpty ? product!.brand : "Generic",
              ),
              specRow("Stock", product!.stock.toString()),
              // specRow(
              //   "Category",
              //    product!.category.isNotEmpty ? product!.category.name : "N/A",
              // ),
              specRow("Average Rating", "${product!.ratings}/5"),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sizeGuideSheet() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Size Guide",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              product!.sizeGuide.isNotEmpty
                  ? product!.sizeGuide
                  : "No size guide available.",
              style: const TextStyle(height: 1.6),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Close"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _keyInfoSheet() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Key Information",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...product!.keyInfo.map((k) => specRow(k.title, k.value)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Close"),
            ),
          ],
        ),
      ),
    );
  }
}
