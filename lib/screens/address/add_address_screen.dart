import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:bumpicare/services/api_service.dart';
import 'package:bumpicare/providers/auth_provider.dart';

class AddAddressScreen extends StatefulWidget {
  final Map<String, dynamic>? editData;
  final String? id;

  const AddAddressScreen({super.key, this.editData, this.id});

  @override
  State<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<AddAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> controllers = {
    'fullName': TextEditingController(),
    'phone': TextEditingController(),
    'pincode': TextEditingController(),
    'city': TextEditingController(),
    'state': TextEditingController(),
    'country': TextEditingController(),
    'addressLine': TextEditingController(),
  };
  
  bool saving = false;
  String addressType = 'Home'; // Home, Work, Other

  @override
  void initState() {
    super.initState();
    if (widget.editData != null) {
      controllers['fullName']!.text = widget.editData!['fullName'] ?? '';
      controllers['phone']!.text = widget.editData!['phone'] ?? '';
      controllers['pincode']!.text = widget.editData!['pincode'] ?? '';
      controllers['city']!.text = widget.editData!['city'] ?? '';
      controllers['state']!.text = widget.editData!['state'] ?? '';
      controllers['country']!.text = widget.editData!['country'] ?? '';
      controllers['addressLine']!.text = widget.editData!['addressLine'] ?? '';
      addressType = widget.editData!['type'] ?? 'Home';
    }
  }

  @override
  void dispose() {
    controllers.forEach((_, controller) => controller.dispose());
    super.dispose();
  }

  Future<void> saveAddress() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => saving = true);
    try {
      final api = ApiService();
      final auth = Provider.of<AuthProvider>(context, listen: false);
      
      final formData = {
        'fullName': controllers['fullName']!.text.trim(),
        'phone': controllers['phone']!.text.trim(),
        'pincode': controllers['pincode']!.text.trim(),
        'city': controllers['city']!.text.trim(),
        'state': controllers['state']!.text.trim(),
        'country': controllers['country']!.text.trim(),
        'addressLine': controllers['addressLine']!.text.trim(),
        'type': addressType,
      };

      dynamic res;
      if (widget.id != null) {
        res = await api.editAddress(widget.id!, formData);
      } else {
        res = await api.addAddress(formData);
      }

      if (!mounted) return;

      if (res.data["success"] == true) {
        final updatedList = res.data["data"];

        // Auto-select newly added address
        if (widget.id == null && updatedList.isNotEmpty) {
          final newAddress = updatedList.last;
          await api.selectAddress(newAddress["_id"]);
          auth.updateUserAddress(updatedList.map((a) {
            a["selected"] = (a["_id"] == newAddress["_id"]);
            return a;
          }).toList());
        } else {
          auth.updateUserAddress(updatedList);
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.id != null
                ? "Address updated successfully ✓"
                : "Address added successfully ✓"),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );

        Navigator.pop(context, updatedList); // ✅ Return updated list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.data["message"] ?? "Failed to save"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      print("❌ Save address error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Error saving address"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _buildTextField({
    required String label,
    required String controllerKey,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
    String? hint,
    IconData? prefixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controllers[controllerKey],
          keyboardType: keyboardType,
          maxLines: maxLines,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
            prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 20) : null,
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.orange.shade700, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red),
            ),
          ),
          validator: validator ?? (v) => v!.trim().isEmpty ? "Required" : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.editData != null;
    
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(isEdit ? "Edit Address" : "Add New Address"),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Contact Details Section
                    _buildSectionHeader("CONTACT DETAILS"),
                    const SizedBox(height: 16),
                    
                    _buildTextField(
                      label: "Full Name",
                      controllerKey: "fullName",
                      hint: "Enter your full name",
                      prefixIcon: Icons.person_outline,
                    ),
                    const SizedBox(height: 16),
                    
                    _buildTextField(
                      label: "Phone Number",
                      controllerKey: "phone",
                      keyboardType: TextInputType.phone,
                      hint: "10-digit mobile number",
                      prefixIcon: Icons.phone_outlined,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      validator: (v) {
                        if (v!.trim().isEmpty) return "Required";
                        if (v.trim().length != 10) return "Enter 10-digit number";
                        return null;
                      },
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Address Details Section
                    _buildSectionHeader("ADDRESS DETAILS"),
                    const SizedBox(height: 16),
                    
                    _buildTextField(
                      label: "House No. / Building / Street",
                      controllerKey: "addressLine",
                      maxLines: 2,
                      hint: "Enter complete address",
                      prefixIcon: Icons.home_outlined,
                    ),
                    const SizedBox(height: 16),
                    
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            label: "Pincode",
                            controllerKey: "pincode",
                            keyboardType: TextInputType.number,
                            hint: "6-digit",
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            validator: (v) {
                              if (v!.trim().isEmpty) return "Required";
                              if (v.trim().length != 6) return "6 digits";
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            label: "City",
                            controllerKey: "city",
                            hint: "City name",
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            label: "State",
                            controllerKey: "state",
                            hint: "State name",
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            label: "Country",
                            controllerKey: "country",
                            hint: "India",
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Address Type Section
                    _buildSectionHeader("SAVE ADDRESS AS"),
                    const SizedBox(height: 12),
                    
                    Row(
                      children: [
                        _buildAddressTypeChip("Home", Icons.home),
                        const SizedBox(width: 12),
                        _buildAddressTypeChip("Work", Icons.work),
                        const SizedBox(width: 12),
                        _buildAddressTypeChip("Other", Icons.location_on),
                      ],
                    ),
                    
                    const SizedBox(height: 100), // Space for button
                  ],
                ),
              ),
            ),
            
            // Bottom Save Button
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: saving ? null : saveAddress,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange.shade700,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      disabledBackgroundColor: Colors.grey.shade300,
                    ),
                    child: saving
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            isEdit ? "UPDATE ADDRESS" : "SAVE ADDRESS",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Colors.grey.shade600,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildAddressTypeChip(String type, IconData icon) {
    final isSelected = addressType == type;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => addressType = type),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.orange.shade50 : Colors.grey.shade50,
            border: Border.all(
              color: isSelected ? Colors.orange.shade700 : Colors.grey.shade300,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.orange.shade700 : Colors.grey.shade600,
              ),
              const SizedBox(width: 6),
              Text(
                type,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.orange.shade700 : Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}