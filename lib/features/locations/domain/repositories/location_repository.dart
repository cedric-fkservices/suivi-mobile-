import 'package:aqua_gestion/core/utils/result.dart';
import 'package:aqua_gestion/features/locations/domain/entities/location_entity.dart';

abstract class LocationRepository {
  Future<Result<LocationEntity>> createLocation({
    required String nom,
    required LocationType type,
    required int capaciteMax,
    required double volumeMetresCubes,
    required String description,
    required bool disponiblePourNouveauLot,
  });

  Stream<List<LocationEntity>> get getLocationsStream;

  Future<Result<LocationEntity>> showLocation({required String id});

  Future<Result<LocationEntity>> updateLocation({
    required String id,
    required String nom,
    required LocationType type,
    required int capaciteMax,
    required double volumeMetresCubes,
    required String description,
  });

  Future<Result<void>> deleteLocation({required String id});
}
