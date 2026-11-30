/// Price typed by the staff: digits with a dot or a comma as decimal
/// separator, rounded to cents. Null when it is not a price of 0 or more.
double? parsePrice(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  if (value == null || value.isNaN || value.isInfinite || value < 0) {
    return null;
  }
  return (value * 100).round() / 100;
}

/// Whole stock typed by the staff. Null when it is empty or not a number.
int? parseStock(String text) {
  final value = int.tryParse(text.trim());
  return value == null || value < 0 ? null : value;
}
