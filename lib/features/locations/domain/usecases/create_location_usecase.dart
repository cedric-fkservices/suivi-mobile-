import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/location_entity.dart';
import '../repositories/location_repository.dart';

class CreateLocationParams {
  final String nom;
  final LocationType type;
  final int capaciteMax;
  final double volumeMetresCubes;
  final String description;
  final bool disponiblePourNouveauLot;

  const CreateLocationParams({
    required this.nom,
    required this.type,
    required this.capaciteMax,
    required this.volumeMetresCubes,
    required this.description,
    required this.disponiblePourNouveauLot,
  });
}

class CreateLocationUseCase
    implements UseCase<LocationEntity, CreateLocationParams> {
  final LocationRepository repository;

  const CreateLocationUseCase({required this.repository});

  @override
  Future<Result<LocationEntity>> call(CreateLocationParams params) {
    return repository.createLocation(
      nom: params.nom,
      type: params.type,
      capaciteMax: params.capaciteMax,
      volumeMetresCubes: params.volumeMetresCubes,
      description: params.description,
      disponiblePourNouveauLot: params.disponiblePourNouveauLot,
    );
  }
}
