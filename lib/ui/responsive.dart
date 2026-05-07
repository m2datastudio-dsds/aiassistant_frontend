import 'package:flutter/material.dart';

class Responsive {
  static double maxContentWidth(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 1100) return 560;
    if (w >= 700) return 520;
    return double.infinity;
  }
}

