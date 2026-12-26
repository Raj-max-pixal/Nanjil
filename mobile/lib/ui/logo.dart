import 'package:flutter/material.dart';

/// The Naanjil logo: the Thiruvalluvar Statue in front of the rising sun.
class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 42});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * .24),
        child: Image.asset('assets/images/logo.jpg',
            width: size,
            height: size,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            semanticLabel: 'Naanjil'),
      );
}
