import 'package:flutter/widgets.dart';

extension PaddingExtension on Widget {
  Widget allPadding(double value) =>
      Padding(padding: EdgeInsets.all(value), child: this);

  Widget symmetricPadding({double vertical = 0, double horizontal = 0}) =>
      Padding(
        padding: EdgeInsets.symmetric(
          vertical: vertical,
          horizontal: horizontal,
        ),
        child: this,
      );

  Widget onlyPadding({
    double top = 0,
    double bottom = 0,
    double start = 0,
    double end = 0,
  }) => Padding(
    padding: EdgeInsetsDirectional.only(
      top: top,
      bottom: bottom,
      start: start,
      end: end,
    ),
    child: this,
  );
}
