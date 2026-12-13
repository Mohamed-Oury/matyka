package com.maty.matyapp.config;

import com.maty.matyapp.assignment.AssignmentStatus;
import com.maty.matyapp.assignment.DeliveryChannel;
import com.maty.matyapp.assignment.PrototypeAssignment;
import com.maty.matyapp.assignment.PrototypeAssignmentRepository;
import com.maty.matyapp.ingredient.Ingredient;
import com.maty.matyapp.ingredient.IngredientCategory;
import com.maty.matyapp.ingredient.IngredientRepository;
import com.maty.matyapp.ingredient.MeasurementUnit;
import com.maty.matyapp.product.Product;
import com.maty.matyapp.product.ProductIngredient;
import com.maty.matyapp.product.ProductRepository;
import com.maty.matyapp.product.ProductStatus;
import com.maty.matyapp.prototype.Prototype;
import com.maty.matyapp.prototype.PrototypeProduct;
import com.maty.matyapp.prototype.PrototypeRepository;
import com.maty.matyapp.prototype.PrototypeStatus;
import com.maty.matyapp.review.ProductReview;
import com.maty.matyapp.review.ProductReviewRepository;
import com.maty.matyapp.review.PurchaseIntent;
import com.maty.matyapp.user.User;
import com.maty.matyapp.user.UserRepository;
import com.maty.matyapp.user.UserRole;
import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;

@Component
@ConditionalOnProperty(name = "app.seed.enabled", havingValue = "true", matchIfMissing = true)
public class DataSeeder implements CommandLineRunner {

    private final UserRepository userRepository;
    private final IngredientRepository ingredientRepository;
    private final ProductRepository productRepository;
    private final PrototypeRepository prototypeRepository;
    private final PrototypeAssignmentRepository assignmentRepository;
    private final ProductReviewRepository reviewRepository;
    private final PasswordEncoder passwordEncoder;

    public DataSeeder(
            UserRepository userRepository,
            IngredientRepository ingredientRepository,
            ProductRepository productRepository,
            PrototypeRepository prototypeRepository,
            PrototypeAssignmentRepository assignmentRepository,
            ProductReviewRepository reviewRepository,
            PasswordEncoder passwordEncoder) {
        this.userRepository = userRepository;
        this.ingredientRepository = ingredientRepository;
        this.productRepository = productRepository;
        this.prototypeRepository = prototypeRepository;
        this.assignmentRepository = assignmentRepository;
        this.reviewRepository = reviewRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    @Transactional
    public void run(String... args) {
        if (userRepository.count() > 0) {
            return;
        }

        // Users
        User maty = createUser("M. Maty", "maty@matyapp.local", "+2250700000001", "maty1234", UserRole.ADMIN);
        User awa = createUser("Awa Koné", "awa.tester@matyapp.local", "+2250700000002", "tester1234", UserRole.TESTER);
        User koffi = createUser("Koffi Kouamé", "koffi.tester@matyapp.local", "+2250700000003", "tester1234", UserRole.TESTER);

        // Starter Ingredients
        Ingredient poivre = createIngredient("ING-POIV-01", "Poivre Noir de Penja", IngredientCategory.EPICE, "Cameroun", "0.0250", "Boisé, intense, légèrement résineux");
        Ingredient gingembre = createIngredient("ING-GING-01", "Gingembre Moulu", IngredientCategory.EPICE, "Côte d'Ivoire", "0.0150", "Vif, citronné, chaud");
        Ingredient ail = createIngredient("ING-AIL-01", "Ail Semoule", IngredientCategory.HERBE, "Local", "0.0120", "Puissant, rond en bouche");
        Ingredient paprika = createIngredient("ING-PAPR-01", "Paprika Fumé", IngredientCategory.EPICE, "Espagne", "0.0180", "Fumé, doux, couleur rouge vif");
        Ingredient piment = createIngredient("ING-PIME-01", "Piment Oiseau Séché", IngredientCategory.PIMENT, "Côte d'Ivoire", "0.0200", "Très piquant, fruité");
        Ingredient thym = createIngredient("ING-THYM-01", "Thym Séché", IngredientCategory.HERBE, "Méditerranée", "0.0140", "Herbacé, frais");
        Ingredient sel = createIngredient("ING-SEL-01", "Sel Fin Marin", IngredientCategory.SEL, "Sénégal", "0.0040", "Salinité nette");
        Ingredient curcuma = createIngredient("ING-CURC-01", "Curcuma Doré", IngredientCategory.EPICE, "Inde", "0.0160", "Terreux, couleur or");

        // Product 1: Mélange Poulet Braisé v1 (en test)
        Product pouletV1 = new Product();
        pouletV1.setCode("PRD-POUL-001-V1");
        pouletV1.setName("Épice Poulet Braisé Maty");
        pouletV1.setVersion(1);
        pouletV1.setCategory("Volaille & Grillades");
        pouletV1.setDescription("Mélange aromatique fumé et légèrement relevé pour poulet braisé.");
        pouletV1.setPreparationNotes("Mélanger à sec puis tamiser finement.");
        pouletV1.setTargetWeightGrams(new BigDecimal("100.00"));
        pouletV1.setStatus(ProductStatus.IN_TESTING);
        pouletV1.setCreatedBy(maty);
        addLine(pouletV1, paprika, "30", "30.00");
        addLine(pouletV1, ail, "25", "25.00");
        addLine(pouletV1, gingembre, "15", "15.00");
        addLine(pouletV1, poivre, "10", "10.00");
        addLine(pouletV1, piment, "10", "10.00");
        addLine(pouletV1, sel, "10", "10.00");
        pouletV1 = productRepository.save(pouletV1);
        pouletV1.setRootProductId(pouletV1.getId());
        pouletV1 = productRepository.save(pouletV1);

        // Product 2: Mélange Poisson Doré v1 (en test)
        Product poissonV1 = new Product();
        poissonV1.setCode("PRD-POIS-001-V1");
        poissonV1.setName("Épice Poisson Doré Maty");
        poissonV1.setVersion(1);
        poissonV1.setCategory("Poissons & Fruits de mer");
        poissonV1.setDescription("Mélange frais au gingembre, curcuma et thym pour poissons grillés.");
        poissonV1.setTargetWeightGrams(new BigDecimal("100.00"));
        poissonV1.setStatus(ProductStatus.IN_TESTING);
        poissonV1.setCreatedBy(maty);
        addLine(poissonV1, curcuma, "30", "30.00");
        addLine(poissonV1, gingembre, "25", "25.00");
        addLine(poissonV1, ail, "20", "20.00");
        addLine(poissonV1, thym, "15", "15.00");
        addLine(poissonV1, sel, "10", "10.00");
        poissonV1 = productRepository.save(poissonV1);
        poissonV1.setRootProductId(poissonV1.getId());
        poissonV1 = productRepository.save(poissonV1);

        // Prototype 1 containing both products
        Prototype proto = new Prototype();
        proto.setCode("PRT-GRIL-001-V1");
        proto.setName("Gamme Grillades & Braise — Lot 1");
        proto.setVersion(1);
        proto.setObjective("Valider l'équilibre aromatique et le niveau de piquant avant production");
        proto.setDescription("Test comparatif de 2 mélanges phares de M. Maty.");
        proto.setBlindTest(false);
        proto.setStatus(PrototypeStatus.IN_TESTING);
        proto.setTargetEndDate(LocalDate.now().plusDays(14));
        proto.setCreatedBy(maty);

        PrototypeProduct pp1 = new PrototypeProduct();
        pp1.setPrototype(proto);
        pp1.setProduct(pouletV1);
        pp1.setSampleLabel("Échantillon A");
        pp1.setDisplayOrder(1);
        proto.getProducts().add(pp1);

        PrototypeProduct pp2 = new PrototypeProduct();
        pp2.setPrototype(proto);
        pp2.setProduct(poissonV1);
        pp2.setSampleLabel("Échantillon B");
        pp2.setDisplayOrder(2);
        proto.getProducts().add(pp2);

        proto = prototypeRepository.save(proto);

        // Assignments
        PrototypeAssignment a1 = new PrototypeAssignment();
        a1.setPrototype(proto);
        a1.setTester(awa);
        a1.setAccessCode("MTY-DEMO01");
        a1.setDeliveryChannel(DeliveryChannel.BOTH);
        a1.setStatus(AssignmentStatus.IN_PROGRESS);
        a1.setSentAt(Instant.now());
        a1.setDueDate(LocalDate.now().plusDays(10));
        a1 = assignmentRepository.save(a1);

        PrototypeAssignment a2 = new PrototypeAssignment();
        a2.setPrototype(proto);
        a2.setTester(koffi);
        a2.setAccessCode("MTY-DEMO02");
        a2.setDeliveryChannel(DeliveryChannel.BOTH);
        a2.setStatus(AssignmentStatus.SENT);
        a2.setSentAt(Instant.now());
        a2.setDueDate(LocalDate.now().plusDays(10));
        assignmentRepository.save(a2);

        // Sample initial review from Awa on Poulet v1
        ProductReview r1 = new ProductReview();
        r1.setAssignment(a1);
        r1.setPrototypeProduct(proto.getProducts().get(0));
        r1.setTester(awa);
        r1.setOverallRating((short) 4);
        r1.setAromaRating((short) 5);
        r1.setTasteRating((short) 4);
        r1.setSpiceLevelRating((short) 5);
        r1.setVisualRating((short) 5);
        r1.setTextureRating((short) 4);
        r1.setPurchaseIntent(PurchaseIntent.YES);
        r1.setStrengths("Très belle odeur fumée et belle couleur sur le poulet");
        r1.setWeaknesses("Un peu trop piquant pour les enfants");
        r1.setSuggestions("Réduire le piment oiseau de 10% à 6% pour une v2 plus grand public");
        r1.setGeneralComment("Excellent produit de base, presque prêt pour la validation !");
        reviewRepository.save(r1);
    }

    private User createUser(String name, String email, String phone, String password, UserRole role) {
        User u = new User();
        u.setFullName(name);
        u.setEmail(email);
        u.setPhone(phone);
        u.setPasswordHash(passwordEncoder.encode(password));
        u.setRole(role);
        return userRepository.save(u);
    }

    private Ingredient createIngredient(String code, String name, IngredientCategory cat, String origin, String cost, String notes) {
        Ingredient i = new Ingredient();
        i.setCode(code);
        i.setName(name);
        i.setCategory(cat);
        i.setOrigin(origin);
        i.setDefaultUnit(MeasurementUnit.G);
        i.setUnitCost(new BigDecimal(cost));
        i.setAromaticNotes(notes);
        i.setStockQuantity(new BigDecimal("1000"));
        return ingredientRepository.save(i);
    }

    private void addLine(Product product, Ingredient ingredient, String qty, String pct) {
        ProductIngredient pi = new ProductIngredient();
        pi.setProduct(product);
        pi.setIngredient(ingredient);
        pi.setQuantity(new BigDecimal(qty));
        pi.setUnit(MeasurementUnit.G);
        pi.setPercentage(new BigDecimal(pct));
        product.getIngredients().add(pi);
    }
}
