import 'package:flutter/material.dart';

class ElectricButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isActive;

  const ElectricButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isActive = false,
  });

  @override
  State<ElectricButton> createState() => _ElectricButtonState();
}

class _ElectricButtonState extends State<ElectricButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(15),
          boxShadow: _isPressed
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    offset: const Offset(2, 2),
                    blurRadius: 5,
                  ),
                ]
              : const [
                  BoxShadow(
                    color: Color(0xFFA3B1C6),
                    offset: Offset(8, 8),
                    blurRadius: 15,
                  ),
                  BoxShadow(
                    color: Color(0xFFFFFFFF),
                    offset: Offset(-8, -8),
                    blurRadius: 15,
                  ),
                ],
        ),
        child: Text(
          widget.text,
          style: TextStyle(
            color: widget.isActive
                ? const Color(0xFFFFD740)
                : const Color(0xFF333333),
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
