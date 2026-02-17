import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class OtpCodeFields extends StatelessWidget {
  const OtpCodeFields({
    required this.controllers, required this.focusNodes, super.key,
    this.onChanged,
    this.autoFocus = false,
    this.enabled = true,
  });

  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;
  final ValueChanged<String>? onChanged;
  final bool autoFocus;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(
        controllers.length,
        (index) => _buildField(context, index),
      ),
    );

  Widget _buildField(BuildContext context, int index) => SizedBox(
      width: 44,
      child: TextField(
        controller: controllers[index],
        focusNode: focusNodes[index],
        autofocus: autoFocus && index == 0,
        enabled: enabled,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        textInputAction: index == controllers.length - 1
            ? TextInputAction.done
            : TextInputAction.next,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(1),
        ],
        decoration: const InputDecoration(counterText: ''),
        onChanged: (value) {
          if (value.isNotEmpty && index < controllers.length - 1) {
            focusNodes[index + 1].requestFocus();
          } else if (value.isEmpty && index > 0) {
            focusNodes[index - 1].requestFocus();
          }
          onChanged?.call(_collectCode());
        },
      ),
    );

  String _collectCode() => controllers.map((controller) => controller.text).join();
}
