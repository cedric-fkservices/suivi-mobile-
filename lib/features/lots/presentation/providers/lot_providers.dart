import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../data/datasources/lot_remote_data_source.dart';
import '../../data/repositories/lot_repository_impl.dart';
import '../../domain/entities/calibrage_repartition.dart';
import '../../domain/entities/filiere_entity.dart';
import '../../domain/entities/lot_entity.dart';
import '../../domain/repositories/lot_repository.dart';
import '../../domain/usecases/ajuster_effectif_usecase.dart';
import '../../domain/usecases/calibrer_lot_usecase.dart';
import '../../domain/usecases/close_lot_usecase.dart';
import '../../domain/usecases/create_lot_usecase.dart';
import '../../domain/usecases/delete_lot_usecase.dart';

final lotRemoteDataSourceProvider = Provider<LotRemoteDataSource>((ref) {
  return LotRemoteDataSourceImpl(client: ref.watch(apiClientProvider));
});

final lotRepositoryProvider = Provider<LotRepository>((ref) {
  return LotRepositoryImpl(
    remoteDataSource: ref.watch(lotRemoteDataSourceProvider),
  );
});

final createLotUseCaseProvider = Provider<CreateLotUseCase>((ref) {
  return CreateLotUseCase(repository: ref.watch(lotRepositoryProvider));
});

final closeLotUseCaseProvider = Provider<CloseLotUseCase>((ref) {
  return CloseLotUseCase(repository: ref.watch(lotRepositoryProvider));
});

final ajusterEffectifUseCaseProvider = Provider<AjusterEffectifUseCase>((ref) {
  return AjusterEffectifUseCase(repository: ref.watch(lotRepositoryProvider));
});

final deleteLotUseCaseProvider = Provider<DeleteLotUseCase>((ref) {
  return DeleteLotUseCase(repository: ref.watch(lotRepositoryProvider));
});

final calibrerLotUseCaseProvider = Provider<CalibrerLotUsecase>((ref) {
  return CalibrerLotUsecase(repository: ref.watch(lotRepositoryProvider));
});

final lotsStreamProvider = StreamProvider<List<LotEntity>>((ref) {
  return ref.watch(lotRepositoryProvider).getLotsStream;
}, retry: (retryCount, error) => null);

final filieresProvider = FutureProvider<List<FiliereEntity>>((ref) async {
  final result = await ref.watch(lotRepositoryProvider).getFilieres();
  return result.when(success: (filieres) => filieres, failure: (f) => throw f);
});

final lotByIdProvider = FutureProvider.family<LotEntity, String>((
  ref,
  id,
) async {
  final result = await ref.watch(lotRepositoryProvider).showLot(id: id);
  return result.when(
    success: (lot) => lot,
    failure: (failure) => throw failure,
  );
});

class LotController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> createLot({
    required String code,
    required String filiere,
    required String espece,
    required String emplacementId,
    required int effectifInitial,
    required DateTime dateDebut,
    required double poidsMoyenInitial,
    required String fournisseur,
    required double coutAchatFcfa,
  }) async {
    state = const AsyncValue.loading();

    final createLotUseCase = ref.read(createLotUseCaseProvider);
    final result = await createLotUseCase.call(
      CreateLotParams(
        code: code,
        filiere: filiere,
        espece: espece,
        emplacementId: emplacementId,
        effectifInitial: effectifInitial,
        dateDebut: dateDebut,
        poidsMoyenInitial: poidsMoyenInitial,
        fournisseur: fournisseur,
        coutAchatFcfa: coutAchatFcfa,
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

  Future<bool> closeLot({
    required String id,
    required int effectifFinal,
    String? affectationId,
  }) async {
    state = const AsyncValue.loading();

    final closeLotUseCase = ref.read(closeLotUseCaseProvider);
    final result = await closeLotUseCase.call(
      CloseLotParams(
        id: id,
        effectifFinal: effectifFinal,
        affectationId: affectationId,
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

  Future<String?> ajusterEffectif({
    required String id,
    required int effectif,
    String? motif,
  }) async {
    state = const AsyncValue.loading();

    final result = await ref
        .read(ajusterEffectifUseCaseProvider)
        .call(AjusterEffectifParams(id: id, effectif: effectif, motif: motif));

    return result.when(
      success: (_) {
        state = const AsyncValue.data(null);
        return null;
      },
      failure: (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return failure.message;
      },
    );
  }

  Future<String?> deleteLot(String id) async {
    state = const AsyncValue.loading();

    final result = await ref.read(deleteLotUseCaseProvider).call(id);

    return result.when(
      success: (_) {
        state = const AsyncValue.data(null);
        return null;
      },
      failure: (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return failure.message;
      },
    );
  }

  Future<bool> calibrerLot({
    required String lotOrigineId,
    required List<CalibrageRepartition> repartitions,
    int? effectifResteCompte,
    String? affectationId,
  }) async {
    state = const AsyncValue.loading();

    final calibrerLotUseCase = ref.read(calibrerLotUseCaseProvider);
    final result = await calibrerLotUseCase.call(
      CalibrerLotParams(
        lotOrigineId: lotOrigineId,
        repartitions: repartitions,
        effectifResteCompte: effectifResteCompte,
        affectationId: affectationId,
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

  Future<String?> affecter({
    required String lotId,
    required String emplacementId,
    required int effectif,
  }) async {
    final result = await ref
        .read(lotRepositoryProvider)
        .affecter(
          lotId: lotId,
          emplacementId: emplacementId,
          effectif: effectif,
        );
    return result.when(success: (_) => null, failure: (f) => f.message);
  }
}

final lotControllerProvider = AsyncNotifierProvider<LotController, void>(
  LotController.new,
);
