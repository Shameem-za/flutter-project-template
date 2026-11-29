import 'package:flutter/material.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:the_responsive_builder/the_responsive_builder.dart';

/// The app's loading indicator. Defaults to the theme's primary colour; pass
/// [color] when it sits on a coloured surface such as a button.
class Loader extends StatelessWidget {
  const Loader({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: LoadingAnimationWidget.waveDots(
        color: color ?? Theme.of(context).colorScheme.primary,
        size: 20.dp,
      ),
    );
  }
}
