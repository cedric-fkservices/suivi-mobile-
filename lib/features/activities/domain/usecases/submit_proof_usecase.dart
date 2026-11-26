import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/activity_repository.dart';

class SubmitProofParams {
  final String id;

  final String titre;

  final List<int>? photo;
  final String? commentaireAgent;
  final int? grammesReels;
  final String? motifNourrissage;
  final int? nombreMorts;
  final double? poidsTotalKg;
  final int? nombrePesees;
  final String? produitId;
  final double? quantiteProduit;

  const SubmitProofParams({
    required this.id,
    required this.titre,
    this.photo,
    this.commentaireAgent,
    this.grammesReels,
    this.motifNourrissage,
    this.nombreMorts,
    this.poidsTotalKg,
    this.nombrePesees,
    this.produitId,
    this.quantiteProduit,
  });
}

class SubmitProofUsecase
    implements UseCase<ProofSubmission, SubmitProofParams> {
  final ActivityRepository repository;

  const SubmitProofUsecase({required this.repository});

  @override
  Future<Result<ProofSubmission>> call(SubmitProofParams params) {
    return repository.submitProof(
      id: params.id,
      titre: params.titre,
      photo: params.photo,
      commentaireAgent: params.commentaireAgent,
      grammesReels: params.grammesReels,
      motifNourrissage: params.motifNourrissage,
      nombreMorts: params.nombreMorts,
      poidsTotalKg: params.poidsTotalKg,
      nombrePesees: params.nombrePesees,
      produitId: params.produitId,
      quantiteProduit: params.quantiteProduit,
    );
  }
}
