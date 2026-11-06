import '../../../../core/network/api_client.dart';
import '../../../../core/network/polling_stream.dart';
import '../../domain/entities/location_entity.dart';
import '../models/location_model.dart';

abstract class LocationRemoteDataSource {
  Future<LocationModel> createLocation({
    required String nom,
    required LocationType type,
    required int capaciteMax,
    required double volumeMetresCubes,
    required String description,
    required bool disponiblePourNouveauLot,
  });

  Future<LocationModel> updateLocation({
    required String id,
    required String nom,
    required LocationType type,
    required int capaciteMax,
    required double volumeMetresCubes,
    required String description,
  });

  Stream<List<LocationModel>> get getLocationsStream;

  Future<LocationModel> showLocation({required String id});

  Future<void> deleteLocation({required String id});
}

class LocationRemoteDataSourceImpl implements LocationRemoteDataSource {
  LocationRemoteDataSourceImpl({required this.client});

  final ApiClient client;

  LocationModel _emplacement(dynamic json) =>
      LocationModel.fromJson(unwrap<Map<String, dynamic>>(json));

  @override
  Future<LocationModel> createLocation({
    required String nom,
    required LocationType type,
    required int capaciteMax,
    required double volumeMetresCubes,
    required String description,
    required bool disponiblePourNouveauLot,
  }) async {
    final json = await client.post(
      '/locations',
      body: {
        'nom': nom,
        'type': type.name,
        'capacite_max': capaciteMax,
        'volume_metres_cubes': volumeMetresCubes,
        if (description.isNotEmpty) 'description': description,
      },
    );
    client.notifyChanged(ApiResources.locations);
    return _emplacement(json);
  }

  @override
  Future<LocationModel> updateLocation({
    required String id,
    required String nom,
    required LocationType type,
    required int capaciteMax,
    required double volumeMetresCubes,
    required String description,
  }) async {
    final json = await client.patch(
      '/locations/$id',
      body: {
        'nom': nom,
        'type': type.name,
        'capacite_max': capaciteMax,
        'volume_metres_cubes': volumeMetresCubes,
        'description': description.isEmpty ? null : description,
      },
    );
    client.notifyChanged(ApiResources.locations);
    return _emplacement(json);
  }

  @override
  Stream<List<LocationModel>> get getLocationsStream {
    return pollingStream(
      client: client,
      resources: {ApiResources.locations},
      fetch: () async {
        final json = await client.get('/locations');
        return unwrap<List<dynamic>>(json)
            .map((l) => LocationModel.fromJson(l as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<LocationModel> showLocation({required String id}) async =>
      _emplacement(await client.get('/locations/$id'));

  @override
  Future<void> deleteLocation({required String id}) async {
    await client.delete('/locations/$id');
    client.notifyChanged(ApiResources.locations);
  }
}
