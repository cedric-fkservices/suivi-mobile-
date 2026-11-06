import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/location_entity.dart';
import '../../domain/repositories/location_repository.dart';
import '../datasources/location_remote_data_source.dart';

class LocationRepositoryImpl implements LocationRepository {
  final LocationRemoteDataSource remoteDataSource;

  const LocationRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Result<LocationEntity>> createLocation({
    required String nom,
    required LocationType type,
    required int capaciteMax,
    required double volumeMetresCubes,
    required String description,
    required bool disponiblePourNouveauLot,
  }) async {
    try {
      final locationModel = await remoteDataSource.createLocation(
        nom: nom,
        type: type,
        capaciteMax: capaciteMax,
        volumeMetresCubes: volumeMetresCubes,
        description: description,
        disponiblePourNouveauLot: disponiblePourNouveauLot,
      );
      return Success(locationModel);
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          'Une erreur inattendue est survenue lors de la création de l\'emplacement.',
        ),
      );
    }
  }

  @override
  Stream<List<LocationEntity>> get getLocationsStream =>
      remoteDataSource.getLocationsStream;

  @override
  Future<Result<LocationEntity>> showLocation({required String id}) async {
    try {
      final locationModel = await remoteDataSource.showLocation(id: id);
      return Success(locationModel);
    } on NotFoundException catch (e) {
      return ResultFailure(NotFoundFailure(e.message));
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          'Une erreur inattendue est survenue lors de la lecture de l\'emplacement.',
        ),
      );
    }
  }

  @override
  Future<Result<LocationEntity>> updateLocation({
    required String id,
    required String nom,
    required LocationType type,
    required int capaciteMax,
    required double volumeMetresCubes,
    required String description,
  }) async {
    try {
      final locationModel = await remoteDataSource.updateLocation(
        id: id,
        nom: nom,
        type: type,
        capaciteMax: capaciteMax,
        volumeMetresCubes: volumeMetresCubes,
        description: description,
      );
      return Success(locationModel);
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          'Une erreur inattendue est survenue lors de la modification de l\'emplacement.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> deleteLocation({required String id}) async {
    try {
      await remoteDataSource.deleteLocation(id: id);
      return const Success(null);
    } on NotFoundException catch (e) {
      return ResultFailure(NotFoundFailure(e.message));
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          'Une erreur inattendue est survenue lors de la suppression de l\'emplacement.',
        ),
      );
    }
  }
}
