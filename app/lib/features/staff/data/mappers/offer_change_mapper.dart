import 'package:bookia_mobile/features/staff/data/dto/offer_change_dto.dart';
import 'package:bookia_mobile/features/stores/domain/entities/store.dart';

/// Adapter (PAT-07): what the API saved, applied on the offer on screen.
extension OfferChangeMapper on OfferChangeDto {
  StoreOffer applyTo(StoreOffer current) =>
      current.copyWith(price: price, stock: stock, isAvailable: isAvailable);
}
