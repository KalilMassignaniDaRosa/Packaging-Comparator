import 'package:flutter/material.dart';

class StepIndicator extends StatelessWidget {
  final int step;
  final bool isActive;

  const StepIndicator({
    super.key,
    required this.step,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        // Cor mais escura para o inativo
        color: isActive ? Colors.blue : Colors.grey[800], 
        shape: BoxShape.circle,
        border: isActive ? Border.all(color: Colors.white, width: 2) : null,
      ),
      child: Center(
        child: Text(
          '$step',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}