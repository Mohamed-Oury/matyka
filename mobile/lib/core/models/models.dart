class UserModel {
  final String id;
  final String fullName;
  final String phone;
  final String? email;
  final String role;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.phone,
    this.email,
    required this.role,
  });

  bool get isCreator => role == 'ADMIN' || role == 'CREATOR';
  bool get isSupervisor => role == 'SUPERVISOR';

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: j['id'] as String,
        fullName: j['fullName'] as String,
        phone: (j['phone'] as String?) ?? '',
        email: j['email'] as String?,
        role: j['role'] as String,
      );
}

class IngredientModel {
  final String id;
  final String code;
  final String name;
  final String category;
  final String? origin;
  final String? supplier;
  final String defaultUnit;
  final double unitCost;
  final String? aromaticNotes;
  final String? allergens;
  final double stockQuantity;

  const IngredientModel({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    this.origin,
    this.supplier,
    required this.defaultUnit,
    required this.unitCost,
    this.aromaticNotes,
    this.allergens,
    required this.stockQuantity,
  });

  factory IngredientModel.fromJson(Map<String, dynamic> j) => IngredientModel(
        id: j['id'] as String,
        code: j['code'] as String,
        name: j['name'] as String,
        category: j['category'] as String,
        origin: j['origin'] as String?,
        supplier: j['supplier'] as String?,
        defaultUnit: j['defaultUnit'] as String? ?? 'G',
        unitCost: (j['unitCost'] as num?)?.toDouble() ?? 0.0,
        aromaticNotes: j['aromaticNotes'] as String?,
        allergens: j['allergens'] as String?,
        stockQuantity: (j['stockQuantity'] as num?)?.toDouble() ?? 0.0,
      );
}

class ProductIngredientModel {
  final String ingredientId;
  final String ingredientCode;
  final String ingredientName;
  final double quantity;
  final String unit;
  final double percentage;
  final double lineCost;
  final String? notes;

  const ProductIngredientModel({
    required this.ingredientId,
    required this.ingredientCode,
    required this.ingredientName,
    required this.quantity,
    required this.unit,
    required this.percentage,
    required this.lineCost,
    this.notes,
  });

  factory ProductIngredientModel.fromJson(Map<String, dynamic> j) =>
      ProductIngredientModel(
        ingredientId: j['ingredientId'] as String,
        ingredientCode: j['ingredientCode'] as String,
        ingredientName: j['ingredientName'] as String,
        quantity: (j['quantity'] as num).toDouble(),
        unit: j['unit'] as String,
        percentage: (j['percentage'] as num).toDouble(),
        lineCost: (j['lineCost'] as num?)?.toDouble() ?? 0.0,
        notes: j['notes'] as String?,
      );
}

class ProductModel {
  final String id;
  final String code;
  final String name;
  final int version;
  final String? rootProductId;
  final String? parentProductId;
  final String? iterationNotes;
  final String? category;
  final String? description;
  final String? preparationNotes;
  final double targetWeightGrams;
  final String status;
  final String? validatedAt;
  final String? validatedByName;
  final String? validationNotes;
  final double totalQuantity;
  final double estimatedCost;
  final List<ProductIngredientModel> ingredients;

  const ProductModel({
    required this.id,
    required this.code,
    required this.name,
    required this.version,
    this.rootProductId,
    this.parentProductId,
    this.iterationNotes,
    this.category,
    this.description,
    this.preparationNotes,
    required this.targetWeightGrams,
    required this.status,
    this.validatedAt,
    this.validatedByName,
    this.validationNotes,
    required this.totalQuantity,
    required this.estimatedCost,
    required this.ingredients,
  });

  factory ProductModel.fromJson(Map<String, dynamic> j) => ProductModel(
        id: j['id'] as String,
        code: j['code'] as String,
        name: j['name'] as String,
        version: j['version'] as int? ?? 1,
        rootProductId: j['rootProductId'] as String?,
        parentProductId: j['parentProductId'] as String?,
        iterationNotes: j['iterationNotes'] as String?,
        category: j['category'] as String?,
        description: j['description'] as String?,
        preparationNotes: j['preparationNotes'] as String?,
        targetWeightGrams: (j['targetWeightGrams'] as num?)?.toDouble() ?? 100,
        status: j['status'] as String,
        validatedAt: j['validatedAt'] as String?,
        validatedByName: j['validatedByName'] as String?,
        validationNotes: j['validationNotes'] as String?,
        totalQuantity: (j['totalQuantity'] as num?)?.toDouble() ?? 0,
        estimatedCost: (j['estimatedCost'] as num?)?.toDouble() ?? 0,
        ingredients: (j['ingredients'] as List<dynamic>? ?? [])
            .map((e) => ProductIngredientModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class PrototypeProductModel {
  final String id;
  final String productId;
  final String productCode;
  final String productName;
  final int productVersion;
  final String productStatus;
  final String sampleLabel;
  final int displayOrder;
  final String decision;
  final String? notes;

  const PrototypeProductModel({
    required this.id,
    required this.productId,
    required this.productCode,
    required this.productName,
    required this.productVersion,
    required this.productStatus,
    required this.sampleLabel,
    required this.displayOrder,
    required this.decision,
    this.notes,
  });

  factory PrototypeProductModel.fromJson(Map<String, dynamic> j) =>
      PrototypeProductModel(
        id: j['id'] as String,
        productId: j['productId'] as String,
        productCode: j['productCode'] as String,
        productName: j['productName'] as String,
        productVersion: j['productVersion'] as int? ?? 1,
        productStatus: j['productStatus'] as String,
        sampleLabel: j['sampleLabel'] as String,
        displayOrder: j['displayOrder'] as int? ?? 1,
        decision: j['decision'] as String? ?? 'PENDING',
        notes: j['notes'] as String?,
      );
}

class PrototypeModel {
  final String id;
  final String code;
  final String name;
  final int version;
  final String? parentPrototypeId;
  final String? iterationNotes;
  final String? objective;
  final String? description;
  final bool blindTest;
  final String status;
  final String? targetEndDate;
  final int assignmentCount;
  final List<PrototypeProductModel> products;

  const PrototypeModel({
    required this.id,
    required this.code,
    required this.name,
    required this.version,
    this.parentPrototypeId,
    this.iterationNotes,
    this.objective,
    this.description,
    required this.blindTest,
    required this.status,
    this.targetEndDate,
    required this.assignmentCount,
    required this.products,
  });

  factory PrototypeModel.fromJson(Map<String, dynamic> j) => PrototypeModel(
        id: j['id'] as String,
        code: j['code'] as String,
        name: j['name'] as String,
        version: j['version'] as int? ?? 1,
        parentPrototypeId: j['parentPrototypeId'] as String?,
        iterationNotes: j['iterationNotes'] as String?,
        objective: j['objective'] as String?,
        description: j['description'] as String?,
        blindTest: j['blindTest'] as bool? ?? false,
        status: j['status'] as String,
        targetEndDate: j['targetEndDate'] as String?,
        assignmentCount: j['assignmentCount'] as int? ?? 0,
        products: (j['products'] as List<dynamic>? ?? [])
            .map((e) => PrototypeProductModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class SampleItemModel {
  final String prototypeProductId;
  final String sampleLabel;
  final String displayName;
  final String? description;
  final int displayOrder;
  final bool alreadyReviewed;

  const SampleItemModel({
    required this.prototypeProductId,
    required this.sampleLabel,
    required this.displayName,
    this.description,
    required this.displayOrder,
    required this.alreadyReviewed,
  });

  factory SampleItemModel.fromJson(Map<String, dynamic> j) => SampleItemModel(
        prototypeProductId: j['prototypeProductId'] as String,
        sampleLabel: j['sampleLabel'] as String,
        displayName: j['displayName'] as String,
        description: j['description'] as String?,
        displayOrder: j['displayOrder'] as int? ?? 1,
        alreadyReviewed: j['alreadyReviewed'] as bool? ?? false,
      );
}

class AssignmentModel {
  final String id;
  final String prototypeId;
  final String prototypeCode;
  final String prototypeName;
  final int prototypeVersion;
  final bool blindTest;
  final String testerId;
  final String testerName;
  final String testerPhone;
  final String accessCode;
  final String deliveryChannel;
  final String status;
  final String? dueDate;
  final int totalSamples;
  final int reviewedSamples;
  final List<SampleItemModel> samples;

  const AssignmentModel({
    required this.id,
    required this.prototypeId,
    required this.prototypeCode,
    required this.prototypeName,
    required this.prototypeVersion,
    required this.blindTest,
    required this.testerId,
    required this.testerName,
    required this.testerPhone,
    required this.accessCode,
    required this.deliveryChannel,
    required this.status,
    this.dueDate,
    required this.totalSamples,
    required this.reviewedSamples,
    required this.samples,
  });

  factory AssignmentModel.fromJson(Map<String, dynamic> j) => AssignmentModel(
        id: j['id'] as String,
        prototypeId: j['prototypeId'] as String,
        prototypeCode: j['prototypeCode'] as String,
        prototypeName: j['prototypeName'] as String,
        prototypeVersion: j['prototypeVersion'] as int? ?? 1,
        blindTest: j['blindTest'] as bool? ?? false,
        testerId: j['testerId'] as String,
        testerName: j['testerName'] as String,
        testerPhone: (j['testerPhone'] as String?) ?? (j['testerEmail'] as String?) ?? '',
        accessCode: j['accessCode'] as String,
        deliveryChannel: j['deliveryChannel'] as String? ?? 'BOTH',
        status: j['status'] as String,
        dueDate: j['dueDate'] as String?,
        totalSamples: j['totalSamples'] as int? ?? 0,
        reviewedSamples: j['reviewedSamples'] as int? ?? 0,
        samples: (j['samples'] as List<dynamic>? ?? [])
            .map((e) => SampleItemModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class ReviewModel {
  final String id;
  final String prototypeProductId;
  final String sampleLabel;
  final String productName;
  final int productVersion;
  final String testerName;
  final int overallRating;
  final int aromaRating;
  final int tasteRating;
  final int spiceLevelRating;
  final int visualRating;
  final int textureRating;
  final String purchaseIntent;
  final String? strengths;
  final String? weaknesses;
  final String? suggestions;
  final String? generalComment;

  const ReviewModel({
    required this.id,
    required this.prototypeProductId,
    required this.sampleLabel,
    required this.productName,
    required this.productVersion,
    required this.testerName,
    required this.overallRating,
    required this.aromaRating,
    required this.tasteRating,
    required this.spiceLevelRating,
    required this.visualRating,
    required this.textureRating,
    required this.purchaseIntent,
    this.strengths,
    this.weaknesses,
    this.suggestions,
    this.generalComment,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> j) => ReviewModel(
        id: j['id'] as String,
        prototypeProductId: j['prototypeProductId'] as String,
        sampleLabel: j['sampleLabel'] as String,
        productName: j['productName'] as String,
        productVersion: j['productVersion'] as int? ?? 1,
        testerName: j['testerName'] as String,
        overallRating: j['overallRating'] as int,
        aromaRating: j['aromaRating'] as int,
        tasteRating: j['tasteRating'] as int,
        spiceLevelRating: j['spiceLevelRating'] as int,
        visualRating: j['visualRating'] as int,
        textureRating: j['textureRating'] as int,
        purchaseIntent: j['purchaseIntent'] as String,
        strengths: j['strengths'] as String?,
        weaknesses: j['weaknesses'] as String?,
        suggestions: j['suggestions'] as String?,
        generalComment: j['generalComment'] as String?,
      );
}

class ProductAnalyticsModel {
  final String prototypeProductId;
  final String productId;
  final String productCode;
  final String productName;
  final int productVersion;
  final String productStatus;
  final String sampleLabel;
  final String decision;
  final int reviewCount;
  final double avgOverall;
  final double avgAroma;
  final double avgTaste;
  final double avgSpiceLevel;
  final double avgVisual;
  final double avgTexture;
  final int purchaseYesCount;
  final int purchaseMaybeCount;
  final int purchaseNoCount;
  final List<String> suggestions;
  final List<ReviewModel> reviews;

  const ProductAnalyticsModel({
    required this.prototypeProductId,
    required this.productId,
    required this.productCode,
    required this.productName,
    required this.productVersion,
    required this.productStatus,
    required this.sampleLabel,
    required this.decision,
    required this.reviewCount,
    required this.avgOverall,
    required this.avgAroma,
    required this.avgTaste,
    required this.avgSpiceLevel,
    required this.avgVisual,
    required this.avgTexture,
    required this.purchaseYesCount,
    required this.purchaseMaybeCount,
    required this.purchaseNoCount,
    required this.suggestions,
    required this.reviews,
  });

  factory ProductAnalyticsModel.fromJson(Map<String, dynamic> j) =>
      ProductAnalyticsModel(
        prototypeProductId: j['prototypeProductId'] as String,
        productId: j['productId'] as String,
        productCode: j['productCode'] as String,
        productName: j['productName'] as String,
        productVersion: j['productVersion'] as int? ?? 1,
        productStatus: j['productStatus'] as String,
        sampleLabel: j['sampleLabel'] as String,
        decision: j['decision'] as String? ?? 'PENDING',
        reviewCount: j['reviewCount'] as int? ?? 0,
        avgOverall: (j['avgOverall'] as num?)?.toDouble() ?? 0,
        avgAroma: (j['avgAroma'] as num?)?.toDouble() ?? 0,
        avgTaste: (j['avgTaste'] as num?)?.toDouble() ?? 0,
        avgSpiceLevel: (j['avgSpiceLevel'] as num?)?.toDouble() ?? 0,
        avgVisual: (j['avgVisual'] as num?)?.toDouble() ?? 0,
        avgTexture: (j['avgTexture'] as num?)?.toDouble() ?? 0,
        purchaseYesCount: j['purchaseYesCount'] as int? ?? 0,
        purchaseMaybeCount: j['purchaseMaybeCount'] as int? ?? 0,
        purchaseNoCount: j['purchaseNoCount'] as int? ?? 0,
        suggestions: (j['suggestions'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        reviews: (j['reviews'] as List<dynamic>? ?? [])
            .map((e) => ReviewModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class PrototypeAnalyticsModel {
  final String prototypeId;
  final String prototypeCode;
  final String prototypeName;
  final int prototypeVersion;
  final int totalAssignments;
  final int completedAssignments;
  final int totalReviews;
  final List<ProductAnalyticsModel> products;

  const PrototypeAnalyticsModel({
    required this.prototypeId,
    required this.prototypeCode,
    required this.prototypeName,
    required this.prototypeVersion,
    required this.totalAssignments,
    required this.completedAssignments,
    required this.totalReviews,
    required this.products,
  });

  factory PrototypeAnalyticsModel.fromJson(Map<String, dynamic> j) =>
      PrototypeAnalyticsModel(
        prototypeId: j['prototypeId'] as String,
        prototypeCode: j['prototypeCode'] as String,
        prototypeName: j['prototypeName'] as String,
        prototypeVersion: j['prototypeVersion'] as int? ?? 1,
        totalAssignments: j['totalAssignments'] as int? ?? 0,
        completedAssignments: j['completedAssignments'] as int? ?? 0,
        totalReviews: j['totalReviews'] as int? ?? 0,
        products: (j['products'] as List<dynamic>? ?? [])
            .map((e) => ProductAnalyticsModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
