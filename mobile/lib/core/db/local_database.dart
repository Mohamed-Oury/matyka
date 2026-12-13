import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/models.dart';

class SyncQueueItem {
  final String id;
  final String method;
  final String path;
  final Map<String, dynamic>? body;
  final String label;
  final String? tempId;
  final String createdAt;

  const SyncQueueItem({
    required this.id,
    required this.method,
    required this.path,
    this.body,
    required this.label,
    this.tempId,
    required this.createdAt,
  });

  factory SyncQueueItem.fromRow(Map<String, Object?> row) => SyncQueueItem(
        id: row['id'] as String,
        method: row['method'] as String,
        path: row['path'] as String,
        body: row['body_json'] != null && (row['body_json'] as String).isNotEmpty
            ? Map<String, dynamic>.from(jsonDecode(row['body_json'] as String) as Map)
            : null,
        label: row['label'] as String,
        tempId: row['temp_id'] as String?,
        createdAt: row['created_at'] as String,
      );
}

class LocalAccountCredentials {
  final UserModel user;
  final String syncPassword;
  final bool accountSynced;

  const LocalAccountCredentials({
    required this.user,
    required this.syncPassword,
    required this.accountSynced,
  });
}

class LocalDatabase {
  static const _dbName = 'matyka_local.db';
  static const _dbVersion = 1;
  static final _random = Random.secure();
  static const _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  final String? customDbPath;
  Database? _db;

  LocalDatabase({this.customDbPath});

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final dbPath = customDbPath ?? p.join(await getDatabasesPath(), _dbName);
    _db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
    return _db!;
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        phone TEXT NOT NULL UNIQUE,
        email TEXT,
        password_hash TEXT NOT NULL,
        sync_password TEXT,
        role TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ingredients (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        origin TEXT,
        supplier TEXT,
        default_unit TEXT NOT NULL DEFAULT 'G',
        unit_cost REAL NOT NULL DEFAULT 0,
        aromatic_notes TEXT,
        allergens TEXT,
        stock_quantity REAL NOT NULL DEFAULT 0,
        synced INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        root_product_id TEXT,
        parent_product_id TEXT,
        iteration_notes TEXT,
        category TEXT,
        description TEXT,
        preparation_notes TEXT,
        target_weight_grams REAL NOT NULL DEFAULT 100,
        status TEXT NOT NULL DEFAULT 'DRAFT',
        validated_at TEXT,
        validated_by_name TEXT,
        validated_from_prototype_id TEXT,
        validation_notes TEXT,
        synced INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE product_ingredients (
        id TEXT PRIMARY KEY,
        product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
        ingredient_id TEXT NOT NULL,
        ingredient_code TEXT NOT NULL,
        ingredient_name TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL DEFAULT 'G',
        percentage REAL NOT NULL DEFAULT 0,
        line_cost REAL NOT NULL DEFAULT 0,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE prototypes (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        parent_prototype_id TEXT,
        iteration_notes TEXT,
        objective TEXT,
        description TEXT,
        blind_test INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'READY',
        target_end_date TEXT,
        synced INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE prototype_products (
        id TEXT PRIMARY KEY,
        prototype_id TEXT NOT NULL REFERENCES prototypes(id) ON DELETE CASCADE,
        product_id TEXT NOT NULL,
        product_code TEXT NOT NULL,
        product_name TEXT NOT NULL,
        product_version INTEGER NOT NULL DEFAULT 1,
        product_status TEXT NOT NULL DEFAULT 'IN_TESTING',
        sample_label TEXT NOT NULL,
        display_order INTEGER NOT NULL DEFAULT 1,
        decision TEXT NOT NULL DEFAULT 'PENDING',
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE prototype_assignments (
        id TEXT PRIMARY KEY,
        prototype_id TEXT NOT NULL REFERENCES prototypes(id) ON DELETE CASCADE,
        tester_id TEXT NOT NULL,
        tester_name TEXT NOT NULL,
        tester_phone TEXT NOT NULL,
        access_code TEXT NOT NULL UNIQUE,
        delivery_channel TEXT NOT NULL DEFAULT 'BOTH',
        status TEXT NOT NULL DEFAULT 'SENT',
        due_date TEXT,
        notes TEXT,
        synced INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE product_reviews (
        id TEXT PRIMARY KEY,
        assignment_id TEXT NOT NULL REFERENCES prototype_assignments(id) ON DELETE CASCADE,
        prototype_product_id TEXT NOT NULL REFERENCES prototype_products(id) ON DELETE CASCADE,
        tester_id TEXT NOT NULL,
        tester_name TEXT NOT NULL,
        overall_rating INTEGER NOT NULL,
        aroma_rating INTEGER NOT NULL,
        taste_rating INTEGER NOT NULL,
        spice_level_rating INTEGER NOT NULL,
        visual_rating INTEGER NOT NULL,
        texture_rating INTEGER NOT NULL,
        purchase_intent TEXT NOT NULL,
        strengths TEXT,
        weaknesses TEXT,
        suggestions TEXT,
        general_comment TEXT,
        synced INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        UNIQUE(assignment_id, prototype_product_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_queue (
        id TEXT PRIMARY KEY,
        method TEXT NOT NULL,
        path TEXT NOT NULL,
        body_json TEXT,
        label TEXT NOT NULL,
        temp_id TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  // -------------------- Helpers --------------------

  static String normalizePhone(String raw) =>
      raw.replaceAll(RegExp(r'[\s\-\.\(\)]'), '').trim();

  static String hashPassword(String raw) =>
      sha256.convert(utf8.encode('matyka_salt_v1::$raw')).toString();

  static String _newLocalId(String prefix) =>
      'local-$prefix-${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(9999)}';

  static String _randomCode(String prefix, String name, {int? version}) {
    final clean = name.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    final pfx = clean.isEmpty ? prefix : clean.substring(0, min(4, clean.length));
    final suf = List.generate(4, (_) => _codeChars[_random.nextInt(_codeChars.length)]).join();
    return version != null ? '$prefix-$pfx-$suf-V$version' : '$prefix-$pfx-$suf';
  }

  static String _newAccessCode() {
    final body = List.generate(6, (_) => _codeChars[_random.nextInt(_codeChars.length)]).join();
    return 'MTY-$body';
  }

  // -------------------- Settings --------------------

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query('app_settings', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String? value) async {
    final db = await database;
    if (value == null) {
      await db.delete('app_settings', where: 'key = ?', whereArgs: [key]);
    } else {
      await db.insert(
        'app_settings',
        {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  // -------------------- Local Auth (Phone + Password) --------------------

  Future<UserModel> registerLocalUser({
    required String fullName,
    required String phone,
    required String password,
    String role = 'CREATOR',
  }) async {
    final db = await database;
    final normPhone = normalizePhone(phone);
    if (normPhone.isEmpty) {
      throw Exception('Veuillez saisir un numéro de téléphone valide');
    }
    if (password.length < 4) {
      throw Exception('Le mot de passe doit contenir au moins 4 caractères');
    }
    final existing = await db.query('users', where: 'phone = ?', whereArgs: [normPhone], limit: 1);
    if (existing.isNotEmpty) {
      throw Exception('Un compte local existe déjà avec ce numéro');
    }
    final id = _newLocalId('usr');
    final now = DateTime.now().toIso8601String();
    await db.insert('users', {
      'id': id,
      'full_name': fullName.trim(),
      'phone': normPhone,
      'password_hash': hashPassword(password),
      'sync_password': password,
      'role': role,
      'synced': 0,
      'created_at': now,
    });
    await setSetting('current_user_id', id);
    await setSetting('account_synced', '0');
    return UserModel(id: id, fullName: fullName.trim(), phone: normPhone, role: role);
  }

  Future<UserModel> loginLocalUser({
    required String phone,
    required String password,
  }) async {
    final db = await database;
    final normPhone = normalizePhone(phone);
    final rows = await db.query('users', where: 'phone = ?', whereArgs: [normPhone], limit: 1);
    if (rows.isEmpty) {
      throw Exception('Aucun compte local trouvé pour ce numéro. Créez un compte d\'abord.');
    }
    final row = rows.first;
    final expectedHash = row['password_hash'] as String;
    if (hashPassword(password) != expectedHash) {
      throw Exception('Numéro ou mot de passe incorrect');
    }
    // Keep sync_password available so manual sync can authenticate/create account on server
    await db.update('users', {'sync_password': password}, where: 'id = ?', whereArgs: [row['id']]);
    await setSetting('current_user_id', row['id'] as String);
    return UserModel(
      id: row['id'] as String,
      fullName: row['full_name'] as String,
      phone: row['phone'] as String,
      email: row['email'] as String?,
      role: row['role'] as String,
    );
  }

  Future<UserModel?> getCurrentUser() async {
    final userId = await getSetting('current_user_id');
    if (userId == null || userId.isEmpty) return null;
    final db = await database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [userId], limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return UserModel(
      id: r['id'] as String,
      fullName: r['full_name'] as String,
      phone: r['phone'] as String,
      email: r['email'] as String?,
      role: r['role'] as String,
    );
  }

  Future<LocalAccountCredentials?> getCurrentAccountForSync() async {
    final userId = await getSetting('current_user_id');
    if (userId == null) return null;
    final db = await database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [userId], limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    final user = UserModel(
      id: r['id'] as String,
      fullName: r['full_name'] as String,
      phone: r['phone'] as String,
      email: r['email'] as String?,
      role: r['role'] as String,
    );
    return LocalAccountCredentials(
      user: user,
      syncPassword: (r['sync_password'] as String?) ?? '',
      accountSynced: (r['synced'] as int? ?? 0) == 1,
    );
  }

  Future<void> markCurrentAccountSynced(String serverUserId, String role) async {
    final userId = await getSetting('current_user_id');
    if (userId == null) return;
    final db = await database;
    await db.update(
      'users',
      {'synced': 1, 'role': role},
      where: 'id = ?',
      whereArgs: [userId],
    );
    await setSetting('account_synced', '1');
    await setSetting('server_user_id', serverUserId);
  }

  Future<void> logoutLocal() async {
    await setSetting('current_user_id', null);
  }

  // -------------------- Sync Queue --------------------

  Future<void> _enqueue(
    Database db, {
    required String method,
    required String path,
    Map<String, dynamic>? body,
    required String label,
    String? tempId,
  }) async {
    await db.insert('sync_queue', {
      'id': _newLocalId('op'),
      'method': method,
      'path': path,
      'body_json': body != null ? jsonEncode(body) : null,
      'label': label,
      'temp_id': tempId,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<SyncQueueItem>> getSyncQueue() async {
    final db = await database;
    final rows = await db.query('sync_queue', orderBy: 'created_at ASC');
    return rows.map(SyncQueueItem.fromRow).toList();
  }

  Future<void> removeSyncQueueItem(String id) async {
    final db = await database;
    await db.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replaceSyncQueue(List<SyncQueueItem> remaining) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('sync_queue');
      for (final op in remaining) {
        await txn.insert('sync_queue', {
          'id': op.id,
          'method': op.method,
          'path': op.path,
          'body_json': op.body != null ? jsonEncode(op.body) : null,
          'label': op.label,
          'temp_id': op.tempId,
          'created_at': op.createdAt,
        });
      }
    });
  }

  // -------------------- 1. Ingredients --------------------

  Future<List<IngredientModel>> listIngredients() async {
    final db = await database;
    final rows = await db.query('ingredients', orderBy: 'name ASC');
    return rows.map(_mapIngredient).toList();
  }

  Future<IngredientModel> saveIngredient({
    String? existingId,
    required String name,
    required String category,
    String? origin,
    String? supplier,
    String defaultUnit = 'G',
    double unitCost = 0.0,
    String? aromaticNotes,
    String? allergens,
    double stockQuantity = 1000,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    final isNew = existingId == null;
    final id = existingId ?? _newLocalId('ing');
    String code;
    if (isNew) {
      code = _randomCode('ING', name);
    } else {
      final old = await db.query('ingredients', where: 'id = ?', whereArgs: [id], limit: 1);
      code = old.isNotEmpty ? old.first['code'] as String : _randomCode('ING', name);
    }

    final payload = {
      'code': code,
      'name': name.trim(),
      'category': category,
      'origin': origin,
      'supplier': supplier,
      'defaultUnit': defaultUnit,
      'unitCost': unitCost,
      'aromaticNotes': aromaticNotes,
      'allergens': allergens,
      'stockQuantity': stockQuantity,
    };

    await db.insert(
      'ingredients',
      {
        'id': id,
        'code': code,
        'name': name.trim(),
        'category': category,
        'origin': origin,
        'supplier': supplier,
        'default_unit': defaultUnit,
        'unit_cost': unitCost,
        'aromatic_notes': aromaticNotes,
        'allergens': allergens,
        'stock_quantity': stockQuantity,
        'synced': 0,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await _enqueue(
      db,
      method: isNew ? 'POST' : 'PUT',
      path: isNew ? '/ingredients' : '/ingredients/$id',
      body: payload,
      label: isNew ? 'Ingrédient : ${name.trim()}' : 'Modifier ingrédient : ${name.trim()}',
      tempId: isNew ? id : null,
    );

    return IngredientModel(
      id: id,
      code: code,
      name: name.trim(),
      category: category,
      origin: origin,
      supplier: supplier,
      defaultUnit: defaultUnit,
      unitCost: unitCost,
      aromaticNotes: aromaticNotes,
      allergens: allergens,
      stockQuantity: stockQuantity,
    );
  }

  // -------------------- 2. Products, v2 & Produits OK --------------------

  Future<List<ProductModel>> listProducts({String? status}) async {
    final db = await database;
    final rows = status != null
        ? await db.query('products',
            where: 'status = ?', whereArgs: [status], orderBy: 'updated_at DESC')
        : await db.query('products', orderBy: 'updated_at DESC');

    final result = <ProductModel>[];
    for (final row in rows) {
      result.add(await _hydrateProduct(db, row));
    }
    return result;
  }

  Future<List<ProductModel>> listValidatedProducts() => listProducts(status: 'VALIDATED');

  Future<List<ProductModel>> listProductVersions(String productId) async {
    final db = await database;
    final currentRows = await db.query('products', where: 'id = ?', whereArgs: [productId], limit: 1);
    if (currentRows.isEmpty) return [];
    final rootId = (currentRows.first['root_product_id'] as String?) ?? productId;
    final rows = await db.query(
      'products',
      where: 'root_product_id = ? OR id = ?',
      whereArgs: [rootId, rootId],
      orderBy: 'version ASC',
    );
    final result = <ProductModel>[];
    for (final row in rows) {
      result.add(await _hydrateProduct(db, row));
    }
    return result;
  }

  Future<Map<String, double>> getProductSensoryAverages(String productId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        COUNT(*) AS cnt,
        AVG(r.overall_rating) AS overall,
        AVG(r.aroma_rating) AS aroma,
        AVG(r.taste_rating) AS taste,
        AVG(r.spice_level_rating) AS spice,
        AVG(r.visual_rating) AS visual,
        AVG(r.texture_rating) AS texture
      FROM product_reviews r
      JOIN prototype_products pp ON pp.id = r.prototype_product_id
      WHERE pp.product_id = ?
    ''', [productId]);
    if (rows.isEmpty || ((rows.first['cnt'] as num?)?.toInt() ?? 0) == 0) {
      return {};
    }
    final r = rows.first;
    return {
      'count': (r['cnt'] as num).toDouble(),
      'overall': (r['overall'] as num).toDouble(),
      'aroma': (r['aroma'] as num).toDouble(),
      'taste': (r['taste'] as num).toDouble(),
      'spice': (r['spice'] as num).toDouble(),
      'visual': (r['visual'] as num).toDouble(),
      'texture': (r['texture'] as num).toDouble(),
    };
  }

  Future<ProductModel> createProduct({
    required String name,
    String? category,
    String? description,
    double targetWeightGrams = 100,
    required Map<String, double> ingredientQuantities,
  }) async {
    final db = await database;
    final id = _newLocalId('prd');
    final code = _randomCode('PRD', name, version: 1);
    final now = DateTime.now().toIso8601String();

    await db.insert('products', {
      'id': id,
      'code': code,
      'name': name.trim(),
      'version': 1,
      'root_product_id': id,
      'category': category,
      'description': description,
      'target_weight_grams': targetWeightGrams,
      'status': 'DRAFT',
      'synced': 0,
      'updated_at': now,
    });

    await _saveProductIngredients(db, id, ingredientQuantities);

    final ingList = ingredientQuantities.entries
        .map((e) => {'ingredientId': e.key, 'quantity': e.value, 'unit': 'G'})
        .toList();

    await _enqueue(
      db,
      method: 'POST',
      path: '/products',
      body: {
        'code': code,
        'name': name.trim(),
        'category': category,
        'description': description,
        'targetWeightGrams': targetWeightGrams,
        'ingredients': ingList,
      },
      label: 'Produit v1 : ${name.trim()}',
      tempId: id,
    );

    final row = (await db.query('products', where: 'id = ?', whereArgs: [id])).first;
    return _hydrateProduct(db, row);
  }

  Future<ProductModel> createProductVersion({
    required ProductModel parent,
    String? name,
    String? iterationNotes,
    String? description,
    Map<String, double>? ingredientQuantities,
  }) async {
    final db = await database;
    final id = _newLocalId('prd');
    final nextVersion = parent.version + 1;
    final baseCode = parent.code.replaceAll(RegExp(r'-V\d+$'), '');
    final code = '$baseCode-V$nextVersion';
    final now = DateTime.now().toIso8601String();
    final effectiveName = (name != null && name.trim().isNotEmpty) ? name.trim() : parent.name;

    final Map<String, double> qtys = ingredientQuantities ??
        {for (final l in parent.ingredients) l.ingredientId: l.quantity};
    final totalQty = qtys.values.fold<double>(0, (a, b) => a + b);

    await db.insert('products', {
      'id': id,
      'code': code,
      'name': effectiveName,
      'version': nextVersion,
      'root_product_id': parent.rootProductId ?? parent.id,
      'parent_product_id': parent.id,
      'iteration_notes': iterationNotes,
      'category': parent.category,
      'description': description ?? parent.description,
      'target_weight_grams': totalQty > 0 ? totalQty : parent.targetWeightGrams,
      'status': 'DRAFT',
      'synced': 0,
      'updated_at': now,
    });

    await _saveProductIngredients(db, id, qtys);

    final ingList = qtys.entries
        .map((e) => {'ingredientId': e.key, 'quantity': e.value, 'unit': 'G'})
        .toList();

    await _enqueue(
      db,
      method: 'POST',
      path: '/products/${parent.id}/new-version',
      body: {
        'name': effectiveName,
        'iterationNotes': iterationNotes,
        'description': description ?? parent.description,
        'targetWeightGrams': totalQty > 0 ? totalQty : parent.targetWeightGrams,
        'ingredients': ingList,
      },
      label: 'Produit v$nextVersion : $effectiveName',
      tempId: id,
    );

    final row = (await db.query('products', where: 'id = ?', whereArgs: [id])).first;
    return _hydrateProduct(db, row);
  }

  Future<void> validateProduct(String productId, {String? sourcePrototypeId, String? notes}) async {
    final db = await database;
    final currentUser = await getCurrentUser();
    final now = DateTime.now().toIso8601String();
    await db.update(
      'products',
      {
        'status': 'VALIDATED',
        'validated_at': now,
        'validated_by_name': currentUser?.fullName,
        'validated_from_prototype_id': sourcePrototypeId,
        'validation_notes': notes,
        'synced': 0,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [productId],
    );
    await db.update(
      'prototype_products',
      {'product_status': 'VALIDATED'},
      where: 'product_id = ?',
      whereArgs: [productId],
    );
    await _enqueue(
      db,
      method: 'POST',
      path: '/products/$productId/validate',
      body: {
        if (sourcePrototypeId != null) 'sourcePrototypeId': sourcePrototypeId,
        if (notes != null && notes.isNotEmpty) 'validationNotes': notes,
      },
      label: 'Validation Produit OK',
    );
  }

  Future<void> rejectProduct(String productId, {String? reason}) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.update(
      'products',
      {
        'status': 'REJECTED',
        'validation_notes': reason,
        'synced': 0,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [productId],
    );
    await db.update(
      'prototype_products',
      {'product_status': 'REJECTED', 'decision': 'REJECTED', 'notes': reason},
      where: 'product_id = ?',
      whereArgs: [productId],
    );
    await _enqueue(
      db,
      method: 'POST',
      path: '/products/$productId/reject',
      body: {
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
      label: 'Refus produit',
    );
  }

  // -------------------- 3. Prototypes & v2 & Decisions --------------------

  Future<List<PrototypeModel>> listPrototypes() async {
    final db = await database;
    final rows = await db.query('prototypes', orderBy: 'updated_at DESC');
    final result = <PrototypeModel>[];
    for (final row in rows) {
      result.add(await _hydratePrototype(db, row));
    }
    return result;
  }

  Future<PrototypeModel> createPrototype({
    required String name,
    String? objective,
    String? description,
    bool blindTest = false,
    required List<String> productIds,
  }) async {
    final db = await database;
    final id = _newLocalId('prt');
    final code = _randomCode('PRT', name, version: 1);
    final now = DateTime.now().toIso8601String();

    await db.insert('prototypes', {
      'id': id,
      'code': code,
      'name': name.trim(),
      'version': 1,
      'objective': objective,
      'description': description,
      'blind_test': blindTest ? 1 : 0,
      'status': 'READY',
      'synced': 0,
      'updated_at': now,
    });

    final payloadProducts = <Map<String, dynamic>>[];
    for (int i = 0; i < productIds.length; i++) {
      final pid = productIds[i];
      final pRows = await db.query('products', where: 'id = ?', whereArgs: [pid], limit: 1);
      if (pRows.isEmpty) continue;
      final pRow = pRows.first;
      if (pRow['status'] == 'DRAFT') {
        await db.update('products', {'status': 'IN_TESTING'}, where: 'id = ?', whereArgs: [pid]);
      }
      final label = 'Échantillon ${String.fromCharCode(65 + (i % 26))}';
      final ppId = _newLocalId('pp');
      await db.insert('prototype_products', {
        'id': ppId,
        'prototype_id': id,
        'product_id': pid,
        'product_code': pRow['code'] as String,
        'product_name': pRow['name'] as String,
        'product_version': pRow['version'] as int,
        'product_status': pRow['status'] == 'DRAFT' ? 'IN_TESTING' : pRow['status'] as String,
        'sample_label': label,
        'display_order': i + 1,
        'decision': 'PENDING',
      });
      payloadProducts.add({
        'productId': pid,
        'sampleLabel': label,
        'displayOrder': i + 1,
      });
    }

    await _enqueue(
      db,
      method: 'POST',
      path: '/prototypes',
      body: {
        'code': code,
        'name': name.trim(),
        'objective': objective,
        'description': description,
        'blindTest': blindTest,
        'products': payloadProducts,
      },
      label: 'Prototype v1 : ${name.trim()}',
      tempId: id,
    );

    final row = (await db.query('prototypes', where: 'id = ?', whereArgs: [id])).first;
    return _hydratePrototype(db, row);
  }

  Future<PrototypeModel> createPrototypeVersion({
    required String parentPrototypeId,
    String? iterationNotes,
    bool copyPreviousTesters = true,
    required List<String> productIds,
  }) async {
    final db = await database;
    final parentRow =
        (await db.query('prototypes', where: 'id = ?', whereArgs: [parentPrototypeId])).first;
    final nextVersion = (parentRow['version'] as int) + 1;
    final id = _newLocalId('prt');
    final baseCode = (parentRow['code'] as String).replaceAll(RegExp(r'-V\d+$'), '');
    final code = '$baseCode-V$nextVersion';
    final now = DateTime.now().toIso8601String();

    await db.insert('prototypes', {
      'id': id,
      'code': code,
      'name': parentRow['name'] as String,
      'version': nextVersion,
      'parent_prototype_id': parentPrototypeId,
      'iteration_notes': iterationNotes,
      'objective': parentRow['objective'],
      'description': parentRow['description'],
      'blind_test': parentRow['blind_test'],
      'status': copyPreviousTesters ? 'IN_TESTING' : 'READY',
      'synced': 0,
      'updated_at': now,
    });

    final payloadProducts = <Map<String, dynamic>>[];
    for (int i = 0; i < productIds.length; i++) {
      final pid = productIds[i];
      final pRows = await db.query('products', where: 'id = ?', whereArgs: [pid], limit: 1);
      if (pRows.isEmpty) continue;
      final pRow = pRows.first;
      final label = 'Échantillon ${String.fromCharCode(65 + (i % 26))}-v$nextVersion';
      await db.insert('prototype_products', {
        'id': _newLocalId('pp'),
        'prototype_id': id,
        'product_id': pid,
        'product_code': pRow['code'] as String,
        'product_name': pRow['name'] as String,
        'product_version': pRow['version'] as int,
        'product_status': pRow['status'] as String,
        'sample_label': label,
        'display_order': i + 1,
        'decision': 'PENDING',
      });
      payloadProducts.add({
        'productId': pid,
        'sampleLabel': label,
        'displayOrder': i + 1,
      });
    }

    if (copyPreviousTesters) {
      final prevAssignments = await db.query(
        'prototype_assignments',
        where: 'prototype_id = ?',
        whereArgs: [parentPrototypeId],
      );
      for (final a in prevAssignments) {
        await db.insert('prototype_assignments', {
          'id': _newLocalId('asg'),
          'prototype_id': id,
          'tester_id': a['tester_id'],
          'tester_name': a['tester_name'],
          'tester_phone': a['tester_phone'],
          'access_code': _newAccessCode(),
          'delivery_channel': a['delivery_channel'] ?? 'BOTH',
          'status': 'SENT',
          'synced': 0,
          'created_at': now,
        });
      }
    }

    await _enqueue(
      db,
      method: 'POST',
      path: '/prototypes/$parentPrototypeId/new-version',
      body: {
        'iterationNotes': iterationNotes,
        'copyPreviousTesters': copyPreviousTesters,
        'products': payloadProducts,
      },
      label: 'Prototype v$nextVersion : ${parentRow['name']}',
      tempId: id,
    );

    final row = (await db.query('prototypes', where: 'id = ?', whereArgs: [id])).first;
    return _hydratePrototype(db, row);
  }

  Future<void> decidePrototypeProduct({
    required String prototypeId,
    required String prototypeProductId,
    required String productId,
    required String decision,
    String? notes,
  }) async {
    final db = await database;
    await db.update(
      'prototype_products',
      {'decision': decision, 'notes': notes},
      where: 'id = ?',
      whereArgs: [prototypeProductId],
    );
    if (decision == 'VALIDATED') {
      await validateProduct(productId, sourcePrototypeId: prototypeId, notes: notes);
    } else if (decision == 'REJECTED') {
      await rejectProduct(productId, reason: notes);
    }
  }

  // -------------------- 4. Testers & Assignments --------------------

  Future<List<UserModel>> listTesters() async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'role = ?',
      whereArgs: ['TESTER'],
      orderBy: 'full_name ASC',
    );
    return rows
        .map((r) => UserModel(
              id: r['id'] as String,
              fullName: r['full_name'] as String,
              phone: r['phone'] as String,
              email: r['email'] as String?,
              role: r['role'] as String,
            ))
        .toList();
  }

  Future<UserModel> createTester({
    required String fullName,
    required String phone,
    String? password,
  }) async {
    final db = await database;
    final normPhone = normalizePhone(phone);
    final existing = await db.query('users', where: 'phone = ?', whereArgs: [normPhone], limit: 1);
    if (existing.isNotEmpty) {
      final r = existing.first;
      return UserModel(
        id: r['id'] as String,
        fullName: r['full_name'] as String,
        phone: r['phone'] as String,
        role: r['role'] as String,
      );
    }
    final id = _newLocalId('tst');
    final rawPass = (password != null && password.isNotEmpty) ? password : '123456';
    await db.insert('users', {
      'id': id,
      'full_name': fullName.trim(),
      'phone': normPhone,
      'password_hash': hashPassword(rawPass),
      'sync_password': rawPass,
      'role': 'TESTER',
      'synced': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
    await _enqueue(
      db,
      method: 'POST',
      path: '/testers',
      body: {
        'fullName': fullName.trim(),
        'phone': normPhone,
        'password': rawPass,
      },
      label: 'Testeur : ${fullName.trim()}',
      tempId: id,
    );
    return UserModel(id: id, fullName: fullName.trim(), phone: normPhone, role: 'TESTER');
  }

  Future<void> assignTesters({
    required String prototypeId,
    required List<String> testerIds,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    final newlyAssignedIds = <String>[];

    for (final tid in testerIds) {
      final existing = await db.query(
        'prototype_assignments',
        where: 'prototype_id = ? AND tester_id = ?',
        whereArgs: [prototypeId, tid],
        limit: 1,
      );
      if (existing.isNotEmpty) continue;
      final tRows = await db.query('users', where: 'id = ?', whereArgs: [tid], limit: 1);
      if (tRows.isEmpty) continue;
      final tRow = tRows.first;
      await db.insert('prototype_assignments', {
        'id': _newLocalId('asg'),
        'prototype_id': prototypeId,
        'tester_id': tid,
        'tester_name': tRow['full_name'] as String,
        'tester_phone': tRow['phone'] as String,
        'access_code': _newAccessCode(),
        'delivery_channel': 'BOTH',
        'status': 'SENT',
        'synced': 0,
        'created_at': now,
      });
      newlyAssignedIds.add(tid);
    }

    if (newlyAssignedIds.isNotEmpty) {
      await db.update('prototypes', {'status': 'IN_TESTING'},
          where: 'id = ?', whereArgs: [prototypeId]);
      await _enqueue(
        db,
        method: 'POST',
        path: '/prototypes/$prototypeId/assignments',
        body: {'testerIds': newlyAssignedIds, 'deliveryChannel': 'BOTH'},
        label: 'Transmission à ${newlyAssignedIds.length} testeur(s)',
      );
    }
  }

  Future<List<AssignmentModel>> listAssignmentsForPrototype(String prototypeId) async {
    final db = await database;
    final rows = await db.query(
      'prototype_assignments',
      where: 'prototype_id = ?',
      whereArgs: [prototypeId],
      orderBy: 'created_at ASC',
    );
    return Future.wait(rows.map((r) => _hydrateAssignment(db, r)));
  }

  Future<List<AssignmentModel>> listMyAssignments() async {
    final user = await getCurrentUser();
    if (user == null) return [];
    final db = await database;
    final rows = await db.query(
      'prototype_assignments',
      where: 'tester_id = ?',
      whereArgs: [user.id],
      orderBy: 'created_at DESC',
    );
    return Future.wait(rows.map((r) => _hydrateAssignment(db, r)));
  }

  Future<AssignmentModel?> getAssignmentByAccessCode(String code) async {
    final db = await database;
    final rows = await db.query(
      'prototype_assignments',
      where: 'UPPER(access_code) = ?',
      whereArgs: [code.trim().toUpperCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _hydrateAssignment(db, rows.first);
  }

  // -------------------- 5. Reviews & Local Analytics --------------------

  Future<void> submitReview({
    required String assignmentId,
    required String prototypeProductId,
    required int overallRating,
    required int aromaRating,
    required int tasteRating,
    required int spiceLevelRating,
    required int visualRating,
    required int textureRating,
    required String purchaseIntent,
    String? strengths,
    String? weaknesses,
    String? suggestions,
    String? generalComment,
  }) async {
    final db = await database;
    final asgRow =
        (await db.query('prototype_assignments', where: 'id = ?', whereArgs: [assignmentId])).first;
    final now = DateTime.now().toIso8601String();

    await db.insert(
      'product_reviews',
      {
        'id': _newLocalId('rev'),
        'assignment_id': assignmentId,
        'prototype_product_id': prototypeProductId,
        'tester_id': asgRow['tester_id'],
        'tester_name': asgRow['tester_name'],
        'overall_rating': overallRating,
        'aroma_rating': aromaRating,
        'taste_rating': tasteRating,
        'spice_level_rating': spiceLevelRating,
        'visual_rating': visualRating,
        'texture_rating': textureRating,
        'purchase_intent': purchaseIntent,
        'strengths': strengths,
        'weaknesses': weaknesses,
        'suggestions': suggestions,
        'general_comment': generalComment,
        'synced': 0,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // Update assignment progress locally
    final protoId = asgRow['prototype_id'] as String;
    final totalSamples = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COUNT(*) FROM prototype_products WHERE prototype_id = ?', [protoId])) ??
        0;
    final reviewedCount = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COUNT(*) FROM product_reviews WHERE assignment_id = ?', [assignmentId])) ??
        0;
    await db.update(
      'prototype_assignments',
      {'status': reviewedCount >= totalSamples && totalSamples > 0 ? 'COMPLETED' : 'IN_PROGRESS'},
      where: 'id = ?',
      whereArgs: [assignmentId],
    );

    await _enqueue(
      db,
      method: 'POST',
      path: '/assignments/code/${asgRow['access_code']}/reviews',
      body: {
        'prototypeProductId': prototypeProductId,
        'overallRating': overallRating,
        'aromaRating': aromaRating,
        'tasteRating': tasteRating,
        'spiceLevelRating': spiceLevelRating,
        'visualRating': visualRating,
        'textureRating': textureRating,
        'purchaseIntent': purchaseIntent,
        'strengths': strengths,
        'weaknesses': weaknesses,
        'suggestions': suggestions,
        'generalComment': generalComment,
      },
      label: 'Avis testeur (${asgRow['tester_name']})',
    );
  }

  Future<List<ReviewModel>> listAllReviews() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT r.*, pp.sample_label, pp.product_name, pp.product_version
      FROM product_reviews r
      JOIN prototype_products pp ON pp.id = r.prototype_product_id
      ORDER BY r.updated_at DESC
    ''');
    return rows
        .map((r) => ReviewModel(
              id: r['id'] as String,
              prototypeProductId: r['prototype_product_id'] as String,
              sampleLabel: r['sample_label'] as String,
              productName: r['product_name'] as String,
              productVersion: r['product_version'] as int,
              testerName: r['tester_name'] as String,
              overallRating: r['overall_rating'] as int,
              aromaRating: r['aroma_rating'] as int,
              tasteRating: r['taste_rating'] as int,
              spiceLevelRating: r['spice_level_rating'] as int,
              visualRating: r['visual_rating'] as int,
              textureRating: r['texture_rating'] as int,
              purchaseIntent: r['purchase_intent'] as String,
              strengths: r['strengths'] as String?,
              weaknesses: r['weaknesses'] as String?,
              suggestions: r['suggestions'] as String?,
              generalComment: r['general_comment'] as String?,
            ))
        .toList();
  }

  Future<PrototypeAnalyticsModel> getPrototypeAnalytics(String prototypeId) async {
    final db = await database;
    final protoRow =
        (await db.query('prototypes', where: 'id = ?', whereArgs: [prototypeId])).first;
    final assignments = await db.query(
      'prototype_assignments',
      where: 'prototype_id = ?',
      whereArgs: [prototypeId],
    );
    final completedAssignments = assignments.where((a) => a['status'] == 'COMPLETED').length;

    final ppRows = await db.query(
      'prototype_products',
      where: 'prototype_id = ?',
      whereArgs: [prototypeId],
      orderBy: 'display_order ASC',
    );

    int totalReviews = 0;
    final productAnalytics = <ProductAnalyticsModel>[];

    for (final pp in ppRows) {
      final revRows = await db.query(
        'product_reviews',
        where: 'prototype_product_id = ?',
        whereArgs: [pp['id']],
        orderBy: 'updated_at DESC',
      );
      totalReviews += revRows.length;

      final reviews = revRows
          .map((r) => ReviewModel(
                id: r['id'] as String,
                prototypeProductId: pp['id'] as String,
                sampleLabel: pp['sample_label'] as String,
                productName: pp['product_name'] as String,
                productVersion: pp['product_version'] as int,
                testerName: r['tester_name'] as String,
                overallRating: r['overall_rating'] as int,
                aromaRating: r['aroma_rating'] as int,
                tasteRating: r['taste_rating'] as int,
                spiceLevelRating: r['spice_level_rating'] as int,
                visualRating: r['visual_rating'] as int,
                textureRating: r['texture_rating'] as int,
                purchaseIntent: r['purchase_intent'] as String,
                strengths: r['strengths'] as String?,
                weaknesses: r['weaknesses'] as String?,
                suggestions: r['suggestions'] as String?,
                generalComment: r['general_comment'] as String?,
              ))
          .toList();

      double avgOf(int Function(ReviewModel) sel) {
        if (reviews.isEmpty) return 0.0;
        final sum = reviews.fold<int>(0, (acc, r) => acc + sel(r));
        return sum / reviews.length;
      }

      productAnalytics.add(ProductAnalyticsModel(
        prototypeProductId: pp['id'] as String,
        productId: pp['product_id'] as String,
        productCode: pp['product_code'] as String,
        productName: pp['product_name'] as String,
        productVersion: pp['product_version'] as int,
        productStatus: pp['product_status'] as String,
        sampleLabel: pp['sample_label'] as String,
        decision: pp['decision'] as String,
        reviewCount: reviews.length,
        avgOverall: avgOf((r) => r.overallRating),
        avgAroma: avgOf((r) => r.aromaRating),
        avgTaste: avgOf((r) => r.tasteRating),
        avgSpiceLevel: avgOf((r) => r.spiceLevelRating),
        avgVisual: avgOf((r) => r.visualRating),
        avgTexture: avgOf((r) => r.textureRating),
        purchaseYesCount: reviews.where((r) => r.purchaseIntent == 'YES').length,
        purchaseMaybeCount: reviews.where((r) => r.purchaseIntent == 'MAYBE').length,
        purchaseNoCount: reviews.where((r) => r.purchaseIntent == 'NO').length,
        suggestions: reviews
            .map((r) => r.suggestions)
            .where((s) => s != null && s.isNotEmpty)
            .cast<String>()
            .toList(),
        reviews: reviews,
      ));
    }

    return PrototypeAnalyticsModel(
      prototypeId: protoRow['id'] as String,
      prototypeCode: protoRow['code'] as String,
      prototypeName: protoRow['name'] as String,
      prototypeVersion: protoRow['version'] as int,
      totalAssignments: assignments.length,
      completedAssignments: completedAssignments,
      totalReviews: totalReviews,
      products: productAnalytics,
    );
  }

  // -------------------- Replace Local DB from Server Snapshot after Sync --------------------

  Future<void> importServerSnapshot({
    required List<IngredientModel> ingredients,
    required List<ProductModel> products,
    required List<PrototypeModel> prototypes,
    required List<UserModel> testers,
    required Map<String, List<AssignmentModel>> assignmentsByPrototype,
    required Map<String, PrototypeAnalyticsModel> analyticsByPrototype,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.delete('product_reviews');
      await txn.delete('prototype_assignments');
      await txn.delete('prototype_products');
      await txn.delete('prototypes');
      await txn.delete('product_ingredients');
      await txn.delete('products');
      await txn.delete('ingredients');

      for (final t in testers) {
        final existing =
            await txn.query('users', where: 'phone = ?', whereArgs: [normalizePhone(t.phone)]);
        if (existing.isEmpty) {
          await txn.insert('users', {
            'id': t.id,
            'full_name': t.fullName,
            'phone': normalizePhone(t.phone),
            'email': t.email,
            'password_hash': hashPassword('123456'),
            'role': 'TESTER',
            'synced': 1,
            'created_at': now,
          });
        }
      }

      for (final i in ingredients) {
        await txn.insert('ingredients', {
          'id': i.id,
          'code': i.code,
          'name': i.name,
          'category': i.category,
          'origin': i.origin,
          'supplier': i.supplier,
          'default_unit': i.defaultUnit,
          'unit_cost': i.unitCost,
          'aromatic_notes': i.aromaticNotes,
          'allergens': i.allergens,
          'stock_quantity': i.stockQuantity,
          'synced': 1,
          'updated_at': now,
        });
      }

      for (final pr in products) {
        await txn.insert('products', {
          'id': pr.id,
          'code': pr.code,
          'name': pr.name,
          'version': pr.version,
          'root_product_id': pr.rootProductId,
          'parent_product_id': pr.parentProductId,
          'iteration_notes': pr.iterationNotes,
          'category': pr.category,
          'description': pr.description,
          'preparation_notes': pr.preparationNotes,
          'target_weight_grams': pr.targetWeightGrams,
          'status': pr.status,
          'validated_at': pr.validatedAt,
          'validated_by_name': pr.validatedByName,
          'validation_notes': pr.validationNotes,
          'synced': 1,
          'updated_at': now,
        });
        for (final line in pr.ingredients) {
          await txn.insert('product_ingredients', {
            'id': _newLocalId('pi'),
            'product_id': pr.id,
            'ingredient_id': line.ingredientId,
            'ingredient_code': line.ingredientCode,
            'ingredient_name': line.ingredientName,
            'quantity': line.quantity,
            'unit': line.unit,
            'percentage': line.percentage,
            'line_cost': line.lineCost,
            'notes': line.notes,
          });
        }
      }

      for (final proto in prototypes) {
        await txn.insert('prototypes', {
          'id': proto.id,
          'code': proto.code,
          'name': proto.name,
          'version': proto.version,
          'parent_prototype_id': proto.parentPrototypeId,
          'iteration_notes': proto.iterationNotes,
          'objective': proto.objective,
          'description': proto.description,
          'blind_test': proto.blindTest ? 1 : 0,
          'status': proto.status,
          'target_end_date': proto.targetEndDate,
          'synced': 1,
          'updated_at': now,
        });
        for (final pp in proto.products) {
          await txn.insert('prototype_products', {
            'id': pp.id,
            'prototype_id': proto.id,
            'product_id': pp.productId,
            'product_code': pp.productCode,
            'product_name': pp.productName,
            'product_version': pp.productVersion,
            'product_status': pp.productStatus,
            'sample_label': pp.sampleLabel,
            'display_order': pp.displayOrder,
            'decision': pp.decision,
            'notes': pp.notes,
          });
        }
        final asgList = assignmentsByPrototype[proto.id] ?? [];
        for (final a in asgList) {
          await txn.insert('prototype_assignments', {
            'id': a.id,
            'prototype_id': proto.id,
            'tester_id': a.testerId,
            'tester_name': a.testerName,
            'tester_phone': a.testerPhone,
            'access_code': a.accessCode,
            'delivery_channel': a.deliveryChannel,
            'status': a.status,
            'due_date': a.dueDate,
            'synced': 1,
            'created_at': now,
          });
        }
        final analytics = analyticsByPrototype[proto.id];
        if (analytics != null && asgList.isNotEmpty) {
          for (final pa in analytics.products) {
            for (final rev in pa.reviews) {
              final matchingAsg = asgList.firstWhere(
                (a) => a.testerName == rev.testerName,
                orElse: () => asgList.first,
              );
              await txn.insert(
                'product_reviews',
                {
                  'id': rev.id,
                  'assignment_id': matchingAsg.id,
                  'prototype_product_id': pa.prototypeProductId,
                  'tester_id': matchingAsg.testerId,
                  'tester_name': rev.testerName,
                  'overall_rating': rev.overallRating,
                  'aroma_rating': rev.aromaRating,
                  'taste_rating': rev.tasteRating,
                  'spice_level_rating': rev.spiceLevelRating,
                  'visual_rating': rev.visualRating,
                  'texture_rating': rev.textureRating,
                  'purchase_intent': rev.purchaseIntent,
                  'strengths': rev.strengths,
                  'weaknesses': rev.weaknesses,
                  'suggestions': rev.suggestions,
                  'general_comment': rev.generalComment,
                  'synced': 1,
                  'updated_at': now,
                },
                conflictAlgorithm: ConflictAlgorithm.replace,
              );
            }
          }
        }
      }
    });
  }

  // -------------------- Private Hydrators --------------------

  IngredientModel _mapIngredient(Map<String, Object?> r) => IngredientModel(
        id: r['id'] as String,
        code: r['code'] as String,
        name: r['name'] as String,
        category: r['category'] as String,
        origin: r['origin'] as String?,
        supplier: r['supplier'] as String?,
        defaultUnit: r['default_unit'] as String? ?? 'G',
        unitCost: (r['unit_cost'] as num?)?.toDouble() ?? 0.0,
        aromaticNotes: r['aromatic_notes'] as String?,
        allergens: r['allergens'] as String?,
        stockQuantity: (r['stock_quantity'] as num?)?.toDouble() ?? 0.0,
      );

  Future<void> _saveProductIngredients(
    Database db,
    String productId,
    Map<String, double> qtys,
  ) async {
    final totalQty = qtys.values.fold<double>(0, (a, b) => a + b);
    for (final entry in qtys.entries) {
      final ingRows =
          await db.query('ingredients', where: 'id = ?', whereArgs: [entry.key], limit: 1);
      final ing = ingRows.isNotEmpty ? _mapIngredient(ingRows.first) : null;
      final pct = totalQty > 0 ? (entry.value / totalQty * 100.0) : 0.0;
      final cost = (ing?.unitCost ?? 0.0) * entry.value;
      await db.insert('product_ingredients', {
        'id': _newLocalId('pi'),
        'product_id': productId,
        'ingredient_id': entry.key,
        'ingredient_code': ing?.code ?? 'LOCAL',
        'ingredient_name': ing?.name ?? 'Ingrédient',
        'quantity': entry.value,
        'unit': ing?.defaultUnit ?? 'G',
        'percentage': double.parse(pct.toStringAsFixed(2)),
        'line_cost': double.parse(cost.toStringAsFixed(2)),
      });
    }
  }

  Future<ProductModel> _hydrateProduct(Database db, Map<String, Object?> r) async {
    final lines = await db.query(
      'product_ingredients',
      where: 'product_id = ?',
      whereArgs: [r['id']],
    );
    final items = lines
        .map((l) => ProductIngredientModel(
              ingredientId: l['ingredient_id'] as String,
              ingredientCode: l['ingredient_code'] as String,
              ingredientName: l['ingredient_name'] as String,
              quantity: (l['quantity'] as num).toDouble(),
              unit: l['unit'] as String,
              percentage: (l['percentage'] as num).toDouble(),
              lineCost: (l['line_cost'] as num).toDouble(),
              notes: l['notes'] as String?,
            ))
        .toList();
    final totalQty = items.fold<double>(0, (a, b) => a + b.quantity);
    final totalCost = items.fold<double>(0, (a, b) => a + b.lineCost);
    return ProductModel(
      id: r['id'] as String,
      code: r['code'] as String,
      name: r['name'] as String,
      version: r['version'] as int,
      rootProductId: r['root_product_id'] as String?,
      parentProductId: r['parent_product_id'] as String?,
      iterationNotes: r['iteration_notes'] as String?,
      category: r['category'] as String?,
      description: r['description'] as String?,
      preparationNotes: r['preparation_notes'] as String?,
      targetWeightGrams: (r['target_weight_grams'] as num).toDouble(),
      status: r['status'] as String,
      validatedAt: r['validated_at'] as String?,
      validatedByName: r['validated_by_name'] as String?,
      validationNotes: r['validation_notes'] as String?,
      totalQuantity: totalQty,
      estimatedCost: totalCost,
      ingredients: items,
    );
  }

  Future<PrototypeModel> _hydratePrototype(Database db, Map<String, Object?> r) async {
    final pps = await db.query(
      'prototype_products',
      where: 'prototype_id = ?',
      whereArgs: [r['id']],
      orderBy: 'display_order ASC',
    );
    final asgCount = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COUNT(*) FROM prototype_assignments WHERE prototype_id = ?', [r['id']])) ??
        0;
    return PrototypeModel(
      id: r['id'] as String,
      code: r['code'] as String,
      name: r['name'] as String,
      version: r['version'] as int,
      parentPrototypeId: r['parent_prototype_id'] as String?,
      iterationNotes: r['iteration_notes'] as String?,
      objective: r['objective'] as String?,
      description: r['description'] as String?,
      blindTest: (r['blind_test'] as int? ?? 0) == 1,
      status: r['status'] as String,
      targetEndDate: r['target_end_date'] as String?,
      assignmentCount: asgCount,
      products: pps
          .map((pp) => PrototypeProductModel(
                id: pp['id'] as String,
                productId: pp['product_id'] as String,
                productCode: pp['product_code'] as String,
                productName: pp['product_name'] as String,
                productVersion: pp['product_version'] as int,
                productStatus: pp['product_status'] as String,
                sampleLabel: pp['sample_label'] as String,
                displayOrder: pp['display_order'] as int,
                decision: pp['decision'] as String,
                notes: pp['notes'] as String?,
              ))
          .toList(),
    );
  }

  Future<AssignmentModel> _hydrateAssignment(Database db, Map<String, Object?> a) async {
    final protoRow =
        (await db.query('prototypes', where: 'id = ?', whereArgs: [a['prototype_id']])).first;
    final blind = (protoRow['blind_test'] as int? ?? 0) == 1;
    final pps = await db.query(
      'prototype_products',
      where: 'prototype_id = ?',
      whereArgs: [a['prototype_id']],
      orderBy: 'display_order ASC',
    );
    final revs = await db.query(
      'product_reviews',
      columns: ['prototype_product_id'],
      where: 'assignment_id = ?',
      whereArgs: [a['id']],
    );
    final reviewedSet = revs.map((r) => r['prototype_product_id'] as String).toSet();

    final samples = pps
        .map((pp) => SampleItemModel(
              prototypeProductId: pp['id'] as String,
              sampleLabel: pp['sample_label'] as String,
              displayName: blind
                  ? pp['sample_label'] as String
                  : '${pp['product_name']} (v${pp['product_version']})',
              description: pp['notes'] as String?,
              displayOrder: pp['display_order'] as int,
              alreadyReviewed: reviewedSet.contains(pp['id'] as String),
            ))
        .toList();

    return AssignmentModel(
      id: a['id'] as String,
      prototypeId: protoRow['id'] as String,
      prototypeCode: protoRow['code'] as String,
      prototypeName: protoRow['name'] as String,
      prototypeVersion: protoRow['version'] as int,
      blindTest: blind,
      testerId: a['tester_id'] as String,
      testerName: a['tester_name'] as String,
      testerPhone: a['tester_phone'] as String,
      accessCode: a['access_code'] as String,
      deliveryChannel: a['delivery_channel'] as String? ?? 'BOTH',
      status: a['status'] as String,
      dueDate: a['due_date'] as String?,
      totalSamples: samples.length,
      reviewedSamples: samples.where((s) => s.alreadyReviewed).length,
      samples: samples,
    );
  }
}
