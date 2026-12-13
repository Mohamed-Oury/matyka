import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../db/local_database.dart';
import '../models/models.dart';
import 'auth_provider.dart';

/// Tous les providers lisent directement la base de données locale SQLite (0 appel réseau).

final ingredientsProvider = FutureProvider<List<IngredientModel>>((ref) {
  return ref.watch(localDbProvider).listIngredients();
});

final productsProvider = FutureProvider<List<ProductModel>>((ref) {
  return ref.watch(localDbProvider).listProducts();
});

final validatedProductsProvider = FutureProvider<List<ProductModel>>((ref) {
  return ref.watch(localDbProvider).listValidatedProducts();
});

final prototypesProvider = FutureProvider<List<PrototypeModel>>((ref) {
  return ref.watch(localDbProvider).listPrototypes();
});

final testersProvider = FutureProvider<List<UserModel>>((ref) {
  return ref.watch(localDbProvider).listTesters();
});

final myAssignmentsProvider = FutureProvider<List<AssignmentModel>>((ref) {
  return ref.watch(localDbProvider).listMyAssignments();
});

final prototypeAssignmentsProvider =
    FutureProvider.family<List<AssignmentModel>, String>((ref, prototypeId) {
  return ref.watch(localDbProvider).listAssignmentsForPrototype(prototypeId);
});

final prototypeAnalyticsProvider =
    FutureProvider.family<PrototypeAnalyticsModel, String>((ref, prototypeId) {
  return ref.watch(localDbProvider).getPrototypeAnalytics(prototypeId);
});

final allReviewsProvider = FutureProvider<List<ReviewModel>>((ref) {
  return ref.watch(localDbProvider).listAllReviews();
});

final pendingSyncQueueProvider = FutureProvider<List<SyncQueueItem>>((ref) {
  return ref.watch(localDbProvider).getSyncQueue();
});
