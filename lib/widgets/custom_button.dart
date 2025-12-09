import 'package:flutter/material.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool loading;

  const CustomButton({super.key,  required this.text, required this.onTap, this.loading = false });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: loading ? null : onTap,
      style: ElevatedButton.styleFrom(minimumSize: Size(double.infinity, 44)),
      child: loading ? SizedBox(width: 18, height:18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text(text),
    );
  }
}
