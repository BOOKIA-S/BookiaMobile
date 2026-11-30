/// Body of `PUT /offers/:id`: the saved `{ price, stock, is_available }`.
class OfferChangeDto {
  const OfferChangeDto({
    required this.price,
    required this.stock,
    required this.isAvailable,
  });

  /// Factory (PAT-05). Throws [FormatException] without a usable price/stock.
  factory OfferChangeDto.fromJson(Map<String, dynamic> json) {
    final price = json['price'];
    final stock = json['stock'];
    if (price is! num || stock is! num || stock != stock.truncate()) {
      throw const FormatException('Invalid offer');
    }
    return OfferChangeDto(
      price: price.toDouble(),
      stock: stock.toInt(),
      isAvailable: json['is_available'] is bool
          ? json['is_available'] as bool
          : stock > 0,
    );
  }

  final double price;
  final int stock;
  final bool isAvailable;
}
