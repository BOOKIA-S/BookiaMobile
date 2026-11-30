import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/staff/domain/repositories/staff_repository.dart';
import 'package:bookia_mobile/features/stores/domain/entities/store.dart';

/// Saves a new price and stock of an offer (screen 17). The rules of the
/// API (price >= 0, whole stock >= 0) are checked here first so the user
/// gets the reason without a round trip.
class UpdateOffer {
  const UpdateOffer(this._staff);

  final StaffRepository _staff;

  Future<StoreOffer> call(
    StoreOffer offer, {
    required double price,
    required int stock,
  }) async {
    if (price.isNaN || price.isInfinite || price < 0) {
      throw const ValidationFailure('Escribe un precio de 0 o más.');
    }
    if (stock < 0) {
      throw const ValidationFailure(
        'Las existencias deben ser un número entero de 0 o más.',
      );
    }
    return _staff.updateOffer(offer, price: price, stock: stock);
  }
}
