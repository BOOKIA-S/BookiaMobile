/// A BOOKIA store (screen 09). Optional fields come as null from the API.
class Store {
  const Store({
    required this.id,
    required this.name,
    required this.address,
    this.phone,
    this.schedule,
    this.mapsUrl,
    this.lat,
    this.lng,
    this.distanceKm,
  });

  final String id;
  final String name;
  final String address;
  final String? phone;
  final String? schedule;
  final String? mapsUrl;
  final double? lat;
  final double? lng;

  /// Straight-line distance from the user, only in `/stores/near` results.
  final double? distanceKm;
}

/// One book of the store catalog with its price and copies.
class StoreOffer {
  const StoreOffer({
    required this.id,
    required this.bookId,
    required this.title,
    required this.author,
    required this.price,
    required this.stock,
    required this.isAvailable,
    this.featuredNote,
  });

  final String id;
  final String bookId;
  final String title;
  final String author;
  final double price;
  final int stock;
  final bool isAvailable;

  /// "Selección del librero": why the store recommends this book, or null.
  final String? featuredNote;

  /// Amber badge: in stock but 2 copies or fewer.
  bool get isLowStock => isAvailable && stock <= 2;

  /// Same offer with a new price, stock or availability.
  StoreOffer copyWith({double? price, int? stock, bool? isAvailable}) =>
      StoreOffer(
        id: id,
        bookId: bookId,
        title: title,
        author: author,
        price: price ?? this.price,
        stock: stock ?? this.stock,
        isAvailable: isAvailable ?? this.isAvailable,
        featuredNote: featuredNote,
      );
}

/// Result of `GET /stores/:id`: the store and its catalog.
class StoreDetail {
  const StoreDetail({required this.store, required this.offers});

  final Store store;
  final List<StoreOffer> offers;
}
