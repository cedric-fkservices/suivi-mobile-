import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/activity_repository.dart';

class SubmitProofParams {
  final String id;

  final String titre;

  final List<int>? photo;
  final String? commentaireAgent;

  const SubmitProofParams({
    required this.id,
    required this.titre,
    this.photo,
    this.commentaireAgent,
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
    );
  }
}
