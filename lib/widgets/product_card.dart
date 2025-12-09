import 'package:bumpicare/providers/subscription_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';

class ProductCard extends StatefulWidget {
  final Product product;
  final VoidCallback? onTap;

  const ProductCard({super.key, required this.product, this.onTap});

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard>
    with SingleTickerProviderStateMixin {
  final Color primaryColor = const Color(0xFF06A096);
  final Color accentColor = const Color(0xFFF88E0F);

  bool _isAddingToCart = false;
  bool _isAddingToWishlist = false;
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _bounceAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  Future<void> _handleCartToggle(
    CartProvider cartProv,
    SubscriptionProvider subProvider,
    String productId,
    bool inCart,
  ) async {
    setState(() => _isAddingToCart = true);
    _bounceController.forward().then((_) => _bounceController.reverse());

    // -----------------------------
    // 1️⃣ SUBSCRIPTION CART LIMIT CHECK (Only when adding)
    // -----------------------------
    if (!inCart) {
      final canAdd = await subProvider.canAddToCart(cartProv.totalItems);

      if (!canAdd) {
        if (!mounted) return;

        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Cart Limit Reached'),
            content: Text(
              'Your current plan allows '
              '${subProvider.currentFeatures?.maxCartItems ?? 5} items in cart.\n\n'
              'Please upgrade to add more items.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(
                    context,
                    '/plans',
                  ); // YOUR SUBSCRIPTION PAGE
                },
                child: const Text('Upgrade'),
              ),
            ],
          ),
        );

        setState(() => _isAddingToCart = false);
        return;
      }
    }

    // -----------------------------
    // 2️⃣ PROCEED WITH ADD / REMOVE
    // -----------------------------
    try {
      if (inCart) {
        await cartProv.removeFromCart(productId);
      } else {
        await cartProv.addToCart(productId);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              inCart ? "Removed from cart" : "Added to cart ✓",
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            backgroundColor: inCart ? Colors.grey.shade700 : Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 1),
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: ${e.toString()}"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAddingToCart = false);
      }
    }
  }

  Future<void> _handleWishlistToggle(
    WishlistProvider wishProv,
    SubscriptionProvider subProvider,
    String productId,
    bool inWishlist,
  ) async {
    setState(() => _isAddingToWishlist = true);
    _bounceController.forward().then((_) => _bounceController.reverse());

    // -----------------------------
    // 1️⃣ SUBSCRIPTION WISHLIST LIMIT CHECK (Only when adding)
    // -----------------------------
    if (!inWishlist) {
      final canAdd = await subProvider.canAddToWishlist(wishProv.totalItems);

      if (!canAdd) {
        if (!mounted) return;

        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Wishlist Limit Reached'),
            content: Text(
              'Your current plan allows '
              '${subProvider.currentFeatures?.maxWishlistItems ?? 10} items in wishlist.\n\n'
              'Upgrade your plan to save more products.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, '/plans'); // Subscription Page
                },
                child: const Text('Upgrade'),
              ),
            ],
          ),
        );

        setState(() => _isAddingToWishlist = false);
        return;
      }
    }

    // -----------------------------
    // 2️⃣ PROCEED WITH ADD / REMOVE
    // -----------------------------
    try {
      if (inWishlist) {
        await wishProv.remove(productId);
      } else {
        await wishProv.add(productId);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              inWishlist ? "Removed from wishlist" : "Added to wishlist ❤️",
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            backgroundColor: inWishlist
                ? Colors.grey.shade700
                : Colors.red.shade400,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 1),
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: ${e.toString()}"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAddingToWishlist = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wishProv = Provider.of<WishlistProvider>(context);
    final cartProv = Provider.of<CartProvider>(context);

    final productId = widget.product.id.isNotEmpty ? widget.product.id : '';
    final subProvider = Provider.of<SubscriptionProvider>(
      context,
      listen: false,
    );

    final inCart = cartProv.items.any(
      (i) => (i['product']['_id'] ?? i['product']['id']) == productId,
    );
    final inWishlist = wishProv.contains(productId);

    // Calculate discount percentage
    final discountPercent =
        widget.product.discountPrice != null &&
            widget.product.discountPrice! < widget.product.price
        ? (((widget.product.price - widget.product.discountPrice!) /
                      widget.product.price) *
                  100)
              .round()
        : 0;

    return GestureDetector(
      onTap: () {
        if (productId.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid product ID'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }

        if (widget.onTap != null) {
          widget.onTap!();
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ========== IMAGE SECTION WITH OVERLAY ICONS ==========
            Stack(
              children: [
                // Product Image
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                  child: AspectRatio(
                    aspectRatio: 1, // Square image for consistency
                    child: Image.network(
                      widget.product.images.isNotEmpty
                          ? widget.product.images[0]
                          : '',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey.shade100,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.image_not_supported_outlined,
                                size: 48,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Image not available",
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          color: Colors.grey.shade50,
                          child: Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                        loadingProgress.expectedTotalBytes!
                                  : null,
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                primaryColor,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // Gradient Overlay at bottom for better text readability
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.1),
                        ],
                      ),
                    ),
                  ),
                ),

                // Discount Badge (Top Left)
                if (discountPercent > 0)
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        "$discountPercent% OFF",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                // Action Buttons (Top Right)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Column(
                    children: [
                      // Wishlist Button
                      ScaleTransition(
                        scale: _isAddingToWishlist
                            ? _bounceAnimation
                            : const AlwaysStoppedAnimation(1.0),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: productId.isEmpty || _isAddingToWishlist
                                ? null
                                : () => _handleWishlistToggle(
                                    wishProv,
                                    subProvider,
                                    productId,
                                    inWishlist,
                                  ),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: _isAddingToWishlist
                                  ? Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.red.shade400,
                                            ),
                                      ),
                                    )
                                  : Icon(
                                      inWishlist
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      color: inWishlist
                                          ? Colors.red
                                          : Colors.grey.shade600,
                                      size: 20,
                                    ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Cart Button
                      ScaleTransition(
                        scale: _isAddingToCart
                            ? _bounceAnimation
                            : const AlwaysStoppedAnimation(1.0),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: productId.isEmpty || _isAddingToCart
                                ? null
                                : () => _handleCartToggle(
                                    cartProv,
                                    subProvider,
                                    productId,
                                    inCart,
                                  ),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: inCart ? primaryColor : Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: _isAddingToCart
                                  ? Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              inCart
                                                  ? Colors.white
                                                  : primaryColor,
                                            ),
                                      ),
                                    )
                                  : Icon(
                                      inCart
                                          ? Icons.shopping_cart
                                          : Icons.shopping_cart_outlined,
                                      color: inCart
                                          ? Colors.white
                                          : primaryColor,
                                      size: 20,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // ========== PRODUCT DETAILS SECTION ==========
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Name
                  Text(
                    widget.product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      height: 1.3,
                      color: Colors.black87,
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Price Section
                  Row(
                    children: [
                      if (discountPercent > 0) ...[
                        Text(
                          "₹${widget.product.discountPrice!.toStringAsFixed(0)}",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: accentColor,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "₹${widget.product.price.toStringAsFixed(0)}",
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 13,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: Colors.grey.shade500,
                          ),
                        ),
                      ] else ...[
                        Text(
                          "₹${widget.product.price.toStringAsFixed(0)}",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: accentColor,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Ratings Section
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          children: [
                            Text(
                              widget.product.ratings.toStringAsFixed(1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.star,
                              color: Colors.white,
                              size: 12,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "(${widget.product.reviewsCount})",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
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
    );
  }
}
