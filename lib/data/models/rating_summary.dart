import 'package:sipup_app/core/utils/json_utils.dart';
import 'package:sipup_app/data/models/catalog_models.dart';

/// `GET /suppliers/me/ratings` and `/partners/me/ratings`.
class RatingSummary {
  final double rating;
  final int ratingCount;
  final List<({String orderNo, ShopReview review})> reviews;

  const RatingSummary({this.rating = 0, this.ratingCount = 0, this.reviews = const []});

  factory RatingSummary.fromJson(dynamic json) {
    final j = Json.map(json);
    return RatingSummary(
      rating: Json.decimal(j['rating']),
      ratingCount: Json.integer(j['ratingCount']),
      reviews: Json.list(j['reviews'], (e) => (orderNo: Json.string(Json.map(e)['orderNo']), review: ShopReview.fromJson(e))),
    );
  }

  /// How many of the listed reviews gave [stars].
  int countOf(int stars) => reviews.where((r) => r.review.stars == stars).length;
}
