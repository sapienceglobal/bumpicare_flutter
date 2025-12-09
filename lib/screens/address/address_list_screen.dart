import 'package:flutter/material.dart';
import 'package:bumpicare/services/api_service.dart';
import 'add_address_screen.dart';
import 'package:provider/provider.dart';
import 'package:bumpicare/providers/auth_provider.dart';

class AddressListScreen extends StatefulWidget {
  final bool fromCheckout;

  const AddressListScreen({super.key, this.fromCheckout = false});

  @override
  State<AddressListScreen> createState() => _AddressListScreenState();
}

class _AddressListScreenState extends State<AddressListScreen> {
  List addresses = [];
  bool loading = true;
  String? selectedId;

  @override
  void initState() {
    super.initState();
    fetchAddresses();
  }

  /// ✅ Fetch all addresses
  Future<void> fetchAddresses() async {
    try {
      final res = await ApiService().getAddresses();
      if (res.statusCode == 200 && res.data["success"] == true) {
        final data = res.data["data"] ?? [];
        if (mounted) {
          setState(() {
            addresses = data;
            selectedId = data.firstWhere(
              (a) => a["selected"] == true,
              orElse: () => data.isNotEmpty ? data[0] : null,
            )?["_id"];
            loading = false;
          });
        }
      } else {
        if (mounted) setState(() => loading = false);
      }
    } catch (e) {
      print("❌ Address fetch error: $e");
      if (mounted) setState(() => loading = false);
    }
  }

  /// ✅ Delete address by ID
  Future<void> deleteAddress(String id) async {
    try {
      final res = await ApiService().deleteAddress(id);
      if (res.statusCode == 200 && res.data["success"] == true) {
        if (mounted) {
          setState(() {
            addresses.removeWhere((a) => a["_id"] == id);
          });
        }
        final auth = Provider.of<AuthProvider>(context, listen: false);
        auth.deleteUserAddress(res.data["data"]);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Address deleted successfully")),
          );
        }
      }
    } catch (e) {
      print("❌ Delete address error: $e");
    }
  }

  /// ✅ Select address (API call + Provider update)
  Future<void> selectAddress(String id) async {
    try {
      final res = await ApiService().selectAddress(id);
      if (res.statusCode == 200 && res.data["success"] == true) {
        if (mounted) {
          setState(() {
            selectedId = id;
            addresses = res.data["data"];
          });
        }

        final auth = Provider.of<AuthProvider>(context, listen: false);
        auth.updateUserAddress(res.data["data"]);

        if (widget.fromCheckout && mounted) {
          Navigator.pop(context, addresses.firstWhere((a) => a["_id"] == id));
        }
      }
    } catch (e) {
      print("❌ Select address error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Addresses"), elevation: 0),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddAddressScreen()),
          );

          // ✅ FIXED: Refresh on any result (true or updated list)
          if (result != null) {
            if (result is List) {
              // If updated list returned, use it
              if (mounted) {
                setState(() {
                  addresses = result;
                  selectedId = result.firstWhere(
                    (a) => a["selected"] == true,
                    orElse: () => result.isNotEmpty ? result[0] : null,
                  )?["_id"];
                });
              }
            } else if (result == true) {
              // If just true returned, fetch fresh data
              fetchAddresses();
            }
          }
        },
        backgroundColor: Colors.orange.shade700,
        label: const Text("Add New"),
        icon: const Icon(Icons.add_location_alt),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : addresses.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_off,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "No addresses found",
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Add your first delivery address",
                    style: TextStyle(color: Colors.grey.shade500),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: addresses.length,
              itemBuilder: (context, i) {
                final a = addresses[i];
                final isSelected = a["_id"] == selectedId;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? Colors.orange.shade700
                          : Colors.grey.shade300,
                      width: isSelected ? 2 : 1,
                    ),
                    color: isSelected
                        ? Colors.orange.withOpacity(0.08)
                        : Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: Icon(
                      isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: isSelected ? Colors.orange.shade700 : Colors.grey,
                      size: 28,
                    ),
                    title: Text(
                      a["fullName"] ?? "",
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        "${a["addressLine"]}, ${a["city"]}, ${a["state"]} - ${a["pincode"]}\n📞 ${a["phone"]}",
                        style: const TextStyle(height: 1.4),
                      ),
                    ),
                    trailing: PopupMenuButton(
                      icon: const Icon(Icons.more_vert),
                      onSelected: (val) async {
                        if (val == "edit") {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  AddAddressScreen(editData: a, id: a["_id"]),
                            ),
                          );
                          // ✅ FIXED: Handle edit result properly
                          if (result != null) {
                            if (result is List) {
                              if (mounted) {
                                setState(() {
                                  addresses = result;
                                });
                              }
                            } else if (result == true) {
                              fetchAddresses();
                            }
                          }
                        } else if (val == "delete") {
                          // Show confirmation dialog
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text("Delete Address?"),
                              content: const Text(
                                "Are you sure you want to delete this address?",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text("Cancel"),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text(
                                    "Delete",
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            deleteAddress(a["_id"]);
                          }
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: "edit", child: Text("Edit")),
                        PopupMenuItem(
                          value: "delete",
                          child: Text(
                            "Delete",
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                    onTap: () => selectAddress(a["_id"]),
                  ),
                );
              },
            ),
    );
  }
}
