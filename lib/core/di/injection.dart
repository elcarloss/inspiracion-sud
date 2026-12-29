import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/asset/inspiration_asset_datasource.dart';
import '../../data/datasources/local/favorites_local_datasource.dart';
import '../../data/datasources/local/inspiration_local_datasource.dart';
import '../../data/datasources/remote/inspiration_remote_datasource.dart';
import '../../data/repositories/inspiration_repository_impl.dart';
import '../../domain/repositories/inspiration_repository.dart';
import '../../domain/usecases/get_favorites.dart';
import '../../domain/usecases/get_featured_inspiration.dart';
import '../../domain/usecases/get_inspirations.dart';
import '../../domain/usecases/search_inspirations.dart';
import '../../domain/usecases/toggle_favorite.dart';
import '../../presentation/blocs/gallery/gallery_bloc.dart';
import '../ads/ad_manager.dart';
import '../network/api_client.dart';
import '../storage/preferences_storage.dart';
import '../utils/share_helper.dart';

/// Contenedor de inyección de dependencias.
final GetIt sl = GetIt.instance;

/// Configura el contenedor de dependencias.
///
/// Debe llamarse una sola vez en `main`, después de inicializar
/// SharedPreferences.
Future<void> setupDependencies() async {
  // Almacenamiento y preferencias.
  final prefs = await SharedPreferences.getInstance();
  sl
    ..registerSingleton<SharedPreferences>(prefs)
    ..registerSingleton<PreferencesStorage>(PreferencesStorage(prefs));

  // Networking.
  sl.registerLazySingleton<ApiClient>(ApiClient.new);

  // Datasources.
  sl
    ..registerLazySingleton<InspirationRemoteDataSource>(
      () => InspirationRemoteDataSourceImpl(sl()),
    )
    ..registerLazySingleton<InspirationLocalDataSource>(
      () => InspirationLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<FavoritesLocalDataSource>(
      () => FavoritesLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<InspirationAssetDataSource>(
      InspirationAssetDataSource.new,
    );

  // Repositorio.
  sl.registerLazySingleton<InspirationRepository>(
    () => InspirationRepositoryImpl(
      remote: sl(),
      local: sl(),
      favorites: sl(),
      assetSource: sl(),
    ),
  );

  // Casos de uso.
  sl
    ..registerLazySingleton(() => GetInspirationsUseCase(sl()))
    ..registerLazySingleton(() => GetFeaturedOfTheDayUseCase(sl()))
    ..registerLazySingleton(() => SearchInspirationsUseCase(sl()))
    ..registerLazySingleton(() => ToggleFavoriteUseCase(sl()))
    ..registerLazySingleton(() => GetFavoritesUseCase(sl()));

  // Servicios.
  sl
    ..registerLazySingleton<AdManager>(() => AdManager(sl()))
    ..registerLazySingleton<ShareHelper>(ShareHelper.new);

  // Blocs de presentación (factory).
  sl.registerFactory(
    () => GalleryBloc(
      getInspirations: sl(),
      searchInspirations: sl(),
      repository: sl(),
    ),
  );
}