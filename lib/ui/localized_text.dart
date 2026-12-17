import 'package:flutter/material.dart';

import '../core/app_language.dart';

/// A [Text] that passes its string through [AppStrings.translate].
///
/// In Nepali the original text is shown unchanged, so existing screens keep
/// their exact wording. In English (and Hindi) the lookup happens at build
/// time, which means a language change rebuilds every label automatically.
class LText extends StatelessWidget {
  const LText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.textScaler,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final TextScaler? textScaler;

  @override
  Widget build(BuildContext context) {
    return Text(
      AppStrings.translate(data),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      textScaler: textScaler,
    );
  }
}
