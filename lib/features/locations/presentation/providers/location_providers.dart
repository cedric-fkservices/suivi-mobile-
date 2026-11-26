import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../data/datasources/location_remote_data_source.dart';
import '../../data/repositories/location_repository_impl.dart';
import '../../domain/entities/location_entity.dart';
import '../../domain/repositories/location_repository.dart';
import '../../domain/usecases/create_location_usecase.dart';
import '../../domain/usecases/delete_location_usecase.dart';
import '../../domain/usecases/show_location_usecase.dart';

final locationTypesProvider = FutureProvider<List<LocationType>>((ref) async {
  final json = await ref.watch(apiClientProvider).get('/location-types');
  return (json['data'] as List<dynamic>)
      .map((t) => LocationType((t as Map<String, dynamic>)['nom'] as String))
      .toList();
});

final locationRemoteDataSourceProvider = Provider<LocationRemoteDataSource>((
  ref,
) {
  return LocationRemoteDataSourceImpl(client: ref.watch(apiClientProvider));
});

final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  return LocationRepositoryImpl(
    remoteDataSource: ref.watch(locationRemoteDataSourceProvider),
  );
});

final createLocationUseCaseProvider = Provider<CreateLocationUseCase>((ref) {
  return CreateLocationUseCase(
    repository: ref.watch(locationRepositoryProvider),
  );
});

final showLocationUseCaseProvider = Provider<ShowLocationUseCase>((ref) {
  return ShowLocationUseCase(repository: ref.watch(locationRepositoryProvider));
});

final deleteLocationUseCaseProvider = Provider<DeleteLocationUseCase>((ref) {
  return DeleteLocationUseCase(
    repository: ref.watch(locationRepositoryProvider),
  );
});

final locationsStreamProvider = StreamProvider<List<LocationEntity>>((ref) {
  return ref.watch(locationRepositoryProvider).getLocationsStream;
}, retry: (retryCount, error) => null);

class LocationController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> createLocation({
    required String nom,
    required LocationType type,
    required int capaciteMax,
    required double volumeMetresCubes,
    required String description,
    required bool disponiblePourNouveauLot,
  }) async {
    state = const AsyncValue.loading();

    final createLocationUseCase = ref.read(createLocationUseCaseProvider);

    final result = await createLocationUseCase.call(
      CreateLocationParams(
        nom: nom,
        type: type,
        capaciteMax: capaciteMax,
        volumeMetresCubes: volumeMetresCubes,
        description: description,
        disponiblePourNouveauLot: disponiblePourNouveauLot,
      ),
    );

    return result.when(
      success: (_) {
        state = const AsyncValue.data(null);
        return true;
      },
      failure: (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
    );
  }

  Future<bool> updateLocation({
    required String id,
    required String nom,
    required LocationType type,
    required int capaciteMax,
    required double volumeMetresCubes,
    required String description,
  }) async {
    state = const AsyncValue.loading();

    final result = await ref
        .read(locationRepositoryProvider)
        .updateLocation(
          id: id,
          nom: nom,
          type: type,
          capaciteMax: capaciteMax,
          volumeMetresCubes: volumeMetresCubes,
          description: description,
        );

    return result.when(
      success: (_) {
        state = const AsyncValue.data(null);
        return true;
      },
      failure: (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
    );
  }

  Future<bool> deleteLocation(String locationId) async {
    state = const AsyncValue.loading();

    final deleteLocationUseCase = ref.read(deleteLocationUseCaseProvider);
    final result = await deleteLocationUseCase.call(locationId);

    return result.when(
      success: (_) {
        state = const AsyncValue.data(null);
        return true;
      },
      failure: (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
    );
  }
}

final locationControllerProvider =
    AsyncNotifierProvider<LocationController, void>(LocationController.new);
