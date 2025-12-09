import 'package:bumpicare/providers/subscription_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/product_card.dart';
import 'login_screen.dart';
import 'search_screen.dart';
import 'address/address_list_screen.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService api = ApiService();
  List<Product> products = [];
  late Map<String, dynamic>? user;
  late List<dynamic> addressList;
  late Map<String, dynamic>? selectedAddress;
  List<Map<String, dynamic>> categories = [];
  String? selectedCategory;
  bool loadingProducts = false;
  bool loadingCategories = false;
  bool isLoadingLocation = false;
  final TextEditingController searchCtrl = TextEditingController();

  final Color primaryColor = const Color(0xFF06A096);
  final Color accentColor = const Color(0xFFF88E0F);

  @override
  void initState() {
    super.initState();
    fetchCategories();
    fetchProducts();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<SubscriptionProvider>(
        context,
        listen: false,
      ).fetchMySubscription();
    });
  }

  Future<void> fetchCategories() async {
    setState(() => loadingCategories = true);
    try {
      final res = await api.getCategory();
      if (res.data['success'] == true) {
        final list = (res.data['categories'] ?? []) as List;
        setState(() {
          categories = [
            {'_id': null, 'name': 'All'},
            ...list.map((e) => {'_id': e['_id'], 'name': e['name']}),
          ];
        });
      }
    } catch (e) {
      debugPrint("Category fetch error: $e");
    } finally {
      setState(() => loadingCategories = false);
    }
  }

  Future<void> fetchProducts([String? category]) async {
    setState(() => loadingProducts = true);
    try {
      final res = await api.getAllProducts(category);

      if (res.data['success'] == true) {
        final list = (res.data['data'] ?? []) as List;
        setState(() {
          products = list.map((e) => Product.fromJson(e)).toList();
        });
      } else {
        setState(() => products = []);
      }
    } catch (e) {
      debugPrint("Product fetch error: $e");
      setState(() => products = []);
    } finally {
      setState(() => loadingProducts = false);
    }
  }

  Future<void> getLocationAutomatically() async {
    try {
      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Location permission denied"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      // 1️⃣ Get device coordinates
      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // 2️⃣ Convert to address
      List<Placemark> placemarks = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );

      final p = placemarks.first;
      if (!mounted) return;
      final auth = Provider.of<AuthProvider>(context, listen: false);

      final addressData = {
        "fullName": auth.user?["name"] ?? "User",
        "phone": auth.user?["phone"] ?? "",
        "pincode": p.postalCode ?? "",
        "city": p.locality ?? "",
        "state": p.administrativeArea ?? "",
        "country": p.country ?? "",
        "addressLine": [
          p.street,
          p.subLocality,
          p.locality,
        ].where((e) => e != null && e.isNotEmpty).join(", "),
      };

      // 3️⃣ Add address using API
      final res = await ApiService().addAddress(addressData);

      if (!mounted) return;

      // ✅ Check response
      if (res.data["success"] == true) {
        final message = res.data["message"] ?? "";

        // Handle duplicate address case
        if (message == "Address already saved") {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("This address is already saved"),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 2),
            ),
          );
          return;
        }

        // Handle successful address addition
        final updatedList = res.data["data"];

        // 4️⃣ Auto-select newly added address
        final newAddr = updatedList.last;
        await ApiService().selectAddress(newAddr["_id"]);

        // 5️⃣ Update Provider to refresh UI instantly
        auth.updateUserAddress(
          updatedList.map((a) {
            a["selected"] = (a["_id"] == newAddr["_id"]);
            return a;
          }).toList(),
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Location selected automatically ✓"),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );

        if (mounted) {
          setState(() {});
        }
      } else {
        // Handle other errors
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.data["message"] ?? "Failed to add address"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print("❌ Location error: $e");

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Failed to fetch location"),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void onSearch() {
    final query = searchCtrl.text.trim();
    if (query.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SearchScreen(query: query)),
      );
    }
  }

  void _showAccountMenu(AuthProvider auth) {
    if (!auth.isLoggedIn) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }
    showMenu(
      context: context,
      position: const RelativeRect.fromLTRB(1000, kToolbarHeight + 10, 10, 0),
      items: [
        const PopupMenuItem(
          value: 'orders',
          child: Row(
            children: [
              Icon(Icons.shopping_bag_outlined, size: 18),
              SizedBox(width: 8),
              Text('My Orders'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 18),
              SizedBox(width: 8),
              Text('Logout'),
            ],
          ),
        ),
      ],
    ).then((val) {
      if (!mounted) return;

      if (val == 'logout') {
        auth.logout();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Logged out')));
      } else if (val == 'orders') {
        Navigator.pushNamed(context, '/myOrder');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context, listen: true);
    final auth = Provider.of<AuthProvider>(context);
    user = auth.user;
    addressList = user != null && user!['address'] != null
        ? user!['address'] as List
        : [];

    selectedAddress = auth.selectedAddress;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: primaryColor,
        elevation: 0,
        title: const Text(
          "Delivery To",
          style: TextStyle(fontSize: 14, color: Colors.white70),
        ),
        actions: [
          if (auth.isLoggedIn) ...[
            // 🛒 Cart Icon
            Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.shopping_cart_outlined,
                    color: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.pushNamed(context, '/cart');
                  },
                ),
                if (cart.totalItems > 0)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        cart.totalItems.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            // ❤️ Wishlist Icon
            IconButton(
              icon: const Icon(Icons.favorite_border, color: Colors.white),
              onPressed: () {
                Navigator.pushNamed(context, '/wishlist');
              },
            ),
          ],

          // 💎 Subscription Icon
          Consumer<SubscriptionProvider>(
            builder: (context, subProvider, _) {
              if (!auth.isLoggedIn) return const SizedBox.shrink();

              return IconButton(
                icon: Icon(
                  subProvider.hasActiveSubscription
                      ? Icons.workspace_premium
                      : Icons.card_membership_outlined,
                  color: subProvider.hasActiveSubscription
                      ? Colors.amber
                      : Colors.white,
                ),
                tooltip: subProvider.hasActiveSubscription
                    ? 'Premium Member'
                    : 'View Plans',
                onPressed: () {
                  Navigator.pushNamed(
                    context,
                    subProvider.hasActiveSubscription
                        ? '/my-subscription'
                        : '/plans',
                  );
                },
              );
            },
          ),

          // 👤 Account Icon (Login/Logout)
          PopupMenuButton(
            icon: const Icon(Icons.person_outline, color: Colors.white),
            onSelected: (val) {
              if (val == 'login') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              } else if (val == 'logout') {
                auth.logout();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Logged out successfully')),
                );
              } else if (val == 'orders') {
                Navigator.pushNamed(context, '/myOrder');
              }
            },
            itemBuilder: (_) => [
              if (!auth.isLoggedIn)
                const PopupMenuItem(
                  value: 'login',
                  child: Row(
                    children: [
                      Icon(Icons.login, size: 18),
                      SizedBox(width: 8),
                      Text('Login / Register'),
                    ],
                  ),
                )
              else ...[
                const PopupMenuItem(
                  value: 'orders',
                  child: Row(
                    children: [
                      Icon(Icons.shopping_bag_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('My Orders'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout, size: 18),
                      SizedBox(width: 8),
                      Text('Logout'),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],

        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(100),
          child: Consumer<AuthProvider>(
            builder: (context, auth, _) {
              // 🕑 Loading state if user data not yet available
              // if (user == null) {
              //   return const SizedBox(
              //     height: 60,
              //     child: Center(
              //       child: CircularProgressIndicator(color: Colors.white),
              //     ),
              //   )
              // }

              return Column(
                children: [
                  if (!auth.isLoggedIn)
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              "Login to view your address",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    InkWell(
                      onTap: () {
                        if (addressList.isEmpty) {
                          Navigator.pushNamed(context, '/addAddress');
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const AddressListScreen(fromCheckout: true),
                            ),
                          );
                        }
                      },

                      child: Row(
                        children: [
                          const SizedBox(width: 16),

                          // 📍 Small Current Location Button
                          GestureDetector(
                            onTap: () async {
                              setState(() => isLoadingLocation = true);

                              await getLocationAutomatically();

                              setState(() => isLoadingLocation = false);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: isLoadingLocation
                                  ? const SizedBox(
                                      height: 16,
                                      width: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.my_location,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          // 🌍 Address Text
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                if (addressList.isEmpty) {
                                  Navigator.pushNamed(context, '/addAddress');
                                } else {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const AddressListScreen(
                                        fromCheckout: true,
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: Text(
                                addressList.isEmpty
                                    ? "Add Address"
                                    : "${selectedAddress!['city']}, ${selectedAddress!['state']}",
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: TextField(
                        controller: searchCtrl,
                        onSubmitted: (_) => onSearch(),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search, color: Colors.grey),
                          hintText: "Search",
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.only(top: 8),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),

      // 🛍 Product Grid Section
      body: RefreshIndicator(
        onRefresh: () => fetchProducts(selectedCategory),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (loadingCategories)
                  const Center(child: CircularProgressIndicator())
                else
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final cat = categories[i];
                        final selected = selectedCategory == cat['_id'];
                        return GestureDetector(
                          onTap: () {
                            setState(() => selectedCategory = cat['_id']);
                            fetchProducts(selectedCategory);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: selected ? accentColor : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected
                                    ? accentColor
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                cat['name'],
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : Colors.black87,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 20),

                if (loadingProducts)
                  const Center(child: CircularProgressIndicator())
                else if (products.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 60),
                    child: Center(child: Text("No products found.")),
                  )
                else
                  // --- inside build() where products list is shown replace existing GridView.builder with this:
                  GridView.builder(
                    shrinkWrap:
                        true, // if inside a SingleChildScrollView - otherwise false
                    physics:
                        const NeverScrollableScrollPhysics(), // if parent scrolls
                    itemCount: products.length,
                    padding: EdgeInsets.zero,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisExtent:
                          340, // <-- fixed visual height per card (adjust: 320..380)
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                    ),
                    // GridView.builder itemBuilder mein:
                    itemBuilder: (context, index) {
                      final p = products[index];
                      return Stack(
                        children: [
                          ProductCard(
                            product: p,
                            onTap: () {
                              Navigator.pushNamed(context, '/product/${p.id}');
                            },
                          ),
                          // ✅ Featured Badge on Card
                          if (p.isFeatured)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.amber.shade400,
                                      Colors.orange.shade500,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(
                                      Icons.star,
                                      color: Colors.white,
                                      size: 10,
                                    ),
                                    SizedBox(width: 2),
                                    Text(
                                      "Featured",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
