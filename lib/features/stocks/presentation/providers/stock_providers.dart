import 'package:aqua_gestion/core/providers/api_providers.dart';
import 'package:aqua_gestion/features/stocks/data/datasources/stock_remote_data_source.dart';
import 'package:aqua_gestion/features/stocks/data/repositories/stock_repository_impl.dart';
import 'package:aqua_gestion/features/stocks/domain/entities/stock_mouvement_entity.dart';
import 'package:aqua_gestion/features/stocks/domain/entities/stock_produit_entity.dart';
import 'package:aqua_gestion/features/stocks/domain/repositories/stock_repository.dart';
import 'package:aqua_gestion/features/stocks/domain/usecases/create_stock_mouvement_usecase.dart';
import 'package:aqua_gestion/features/stocks/domain/usecases/create_stock_produit_usecase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final stockRemoteDataSourceProvider = Provider<StockRemoteDataSource>((ref) {
  return StockRemoteDataSourceImpl(client: ref.watch(apiClientProvider));
});

final stockProduitRepositoryProvider = Provider<StockRepository>((ref) {
  return StockRepositoryImpl(
    remoteDataSource: ref.watch(stockRemoteDataSourceProvider),
  );
});

final createStockMouvementUseCaseProvider =
    Provider<CreateStockMouvementUsecase>((ref) {
      return CreateStockMouvementUsecase(
        repository: ref.watch(stockProduitRepositoryProvider),
      );
    });

final createStockProduitUsecaseProvider = Provider<CreateStockProduitUsecase>((
  ref,
) {
  return CreateStockProduitUsecase(
    repository: ref.watch(stockProduitRepositoryProvider),
  );
});

final getStockProduitsStreamProvider = StreamProvider<List<StockProduitEntity>>(
  (ref) {
    return ref.watch(stockProduitRepositoryProvider).getProduitsStream;
  },
  retry: (retryCount, error) => null,
);

final stockMouvementsStreamProvider =
    StreamProvider.family<List<StockMouvementEntity>, String>((ref, produitId) {
      return ref
          .watch(stockProduitRepositoryProvider)
          .getMouvementsStream(produitId: produitId);
    }, retry: (retryCount, error) => null);

final stockProduitByIdProvider =
    FutureProvider.family<StockProduitEntity, String>((ref, id) async {
      final result = await ref
          .watch(stockProduitRepositoryProvider)
          .showProduit(id: id);
      return result.when(
        success: (produit) => produit,
        failure: (failure) => throw failure,
      );
    });

class StockController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> createProduit({
    required String nom,
    required CategorieProduit categorie,
    required double quantiteActuelle,
    required String unite,
    required double seuilAlerte,
    required String fournisseur,
    required double prixMoyenUnitaire,
    DateTime? dateExpirationProche,
    double? poidsUnitaireKg,
  }) async {
    state = const AsyncValue.loading();

    final createStockProduitUsecase = ref.read(
      createStockProduitUsecaseProvider,
    );
    final result = await createStockProduitUsecase.call(
      CreateStockProduitParams(
        nom: nom,
        categorie: categorie,
        quantiteActuelle: quantiteActuelle,
        unite: unite,
        seuilAlerte: seuilAlerte,
        fournisseur: fournisseur,
        prixMoyenUnitaire: prixMoyenUnitaire,
        dateExpirationProche: dateExpirationProche,
        poidsUnitaireKg: poidsUnitaireKg,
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

  Future<bool> createMouvement({
    required String produitId,
    required TypeMouvement type,
    required double quantite,
    double? prixUnitaire,
    String? numeroLotFournisseur,
    DateTime? dateExpiration,
    String? lotDestinataireId,
    String? motif,
    String? siteId,
    DateTime? dateMouvement,
  }) async {
    state = const AsyncValue.loading();

    final createStockMouvementUsecase = ref.read(
      createStockMouvementUseCaseProvider,
    );
    final result = await createStockMouvementUsecase.call(
      CreateStockMouvementParams(
        produitId: produitId,
        type: type,
        quantite: quantite,
        prixUnitaire: prixUnitaire,
        numeroLotFournisseur: numeroLotFournisseur,
        dateExpiration: dateExpiration,
        lotDestinataireId: lotDestinataireId,
        motif: motif,
        siteId: siteId,
        dateMouvement: dateMouvement,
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
}

final stockControllerProvider = AsyncNotifierProvider<StockController, void>(
  StockController.new,
);
