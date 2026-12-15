/// 響應式斷點：寬度 ≥ 840 視為平板（UI_DESIGN.md）。不要寫死 390 寬。
class Breakpoints {
  static const double tablet = 840;
  static const double contentMaxWidth = 1100;

  static bool isTablet(double width) => width >= tablet;
}
