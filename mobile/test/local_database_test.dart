import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:matyapp_mobile/core/db/local_database.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('Full 100% local SQLite workflow (phone auth, v1 -> review -> v2 -> Produits OK + sync queue)',
      () async {
    final db = LocalDatabase(customDbPath: inMemoryDatabasePath);

    // 1. Local registration & login by phone + password
    final user = await db.registerLocalUser(
      fullName: 'M. Maty',
      phone: '07 00 11 22 33',
      password: 'secret',
      role: 'CREATOR',
    );
    expect(user.phone, '0700112233');

    await db.logoutLocal();
    final loggedIn = await db.loginLocalUser(phone: '0700112233', password: 'secret');
    expect(loggedIn.fullName, 'M. Maty');

    // 2. Ingredients
    final ing1 = await db.saveIngredient(name: 'Poivre Noir', category: 'EPICE', unitCost: 0.02);
    final ing2 = await db.saveIngredient(name: 'Paprika Fumé', category: 'EPICE', unitCost: 0.03);

    // 3. Product v1
    final prdV1 = await db.createProduct(
      name: 'Mélange Grillade MATYKA',
      category: 'Grillades',
      ingredientQuantities: {ing1.id: 40, ing2.id: 60},
    );
    expect(prdV1.version, 1);
    expect(prdV1.ingredients.length, 2);

    // 4. Prototype v1 + Tester + Assignment
    final protoV1 = await db.createPrototype(
      name: 'Lot Test 1',
      blindTest: true,
      productIds: [prdV1.id],
    );
    final tester = await db.createTester(fullName: 'Awa', phone: '0700998877');
    await db.assignTesters(prototypeId: protoV1.id, testerIds: [tester.id]);

    final assignments = await db.listAssignmentsForPrototype(protoV1.id);
    expect(assignments.length, 1);

    // 5. Sensory review locally
    await db.submitReview(
      assignmentId: assignments.first.id,
      prototypeProductId: protoV1.products.first.id,
      overallRating: 4,
      aromaRating: 5,
      tasteRating: 4,
      spiceLevelRating: 3,
      visualRating: 5,
      textureRating: 4,
      purchaseIntent: 'YES',
      suggestions: 'Un peu plus de paprika en v2',
    );

    final analytics = await db.getPrototypeAnalytics(protoV1.id);
    expect(analytics.totalReviews, 1);
    expect(analytics.products.first.avgOverall, 4.0);

    // 6. Product v2 & Validate -> Produits OK
    final prdV2 = await db.createProductVersion(
      parent: prdV1,
      iterationNotes: 'Plus de paprika',
      ingredientQuantities: {ing1.id: 30, ing2.id: 70},
    );
    expect(prdV2.version, 2);

    await db.validateProduct(prdV2.id, notes: 'Validé pour production');
    final validated = await db.listValidatedProducts();
    expect(validated.length, 1);
    expect(validated.first.id, prdV2.id);

    // 6b. Reject v1 and verify Supervisor global reviews query
    await db.rejectProduct(prdV1.id, reason: 'Trop piquant');
    final allProducts = await db.listProducts();
    expect(allProducts.where((p) => p.status == 'REJECTED').length, 1);
    final allReviews = await db.listAllReviews();
    expect(allReviews.length, 1);
    expect(allReviews.first.testerName, 'Awa');

    // 7. Pending sync queue recorded everything for manual sync
    final queue = await db.getSyncQueue();
    expect(queue.length, greaterThanOrEqualTo(7));

    await db.close();
  });
}
