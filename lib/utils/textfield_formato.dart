import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CustomTextFormField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  const CustomTextFormField({
    super.key,
    required this.controller,
    required this.labelText,
    this.keyboardType,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,

      keyboardType: keyboardType ?? const TextInputType.numberWithOptions(decimal: true),

      inputFormatters: inputFormatters ?? [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*[,]?\d{0,2}')),
      ],

      style: const TextStyle(color: Colors.white),

      decoration: InputDecoration(
        labelText: labelText,
        labelStyle: const TextStyle(color: Colors.white),
      ),

      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Por favor, preencha este campo';
        }
        return null;
      },
    );
  }
}
