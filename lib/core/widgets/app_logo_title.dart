import 'package:flutter/material.dart';

/// Reusable AppBar title widget showing the MapMinder logo + text label.
/// Use this as the [title] property of any [AppBar].
class AppLogoTitle extends StatelessWidget {
  const AppLogoTitle({
    super.key,
    required this.title,
    this.logoSize = 32.0,
  });

  final String title;
  final double logoSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/app_logo.png',
          width: logoSize,
          height: logoSize,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: Theme.of(context).appBarTheme.titleTextStyle ??
              Theme.of(context).textTheme.titleLarge,
        ),
      ],
    );
  }
}
