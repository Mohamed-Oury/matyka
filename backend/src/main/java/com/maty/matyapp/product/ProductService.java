package com.maty.matyapp.product;

import com.maty.matyapp.common.BusinessException;
import com.maty.matyapp.common.ResourceNotFoundException;
import com.maty.matyapp.ingredient.Ingredient;
import com.maty.matyapp.ingredient.IngredientService;
import com.maty.matyapp.ingredient.MeasurementUnit;
import com.maty.matyapp.security.CurrentUserService;
import com.maty.matyapp.user.User;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
import java.util.*;

@Service
public class ProductService {

    private final ProductRepository productRepository;
    private final IngredientService ingredientService;
    private final CurrentUserService currentUserService;

    public ProductService(
            ProductRepository productRepository,
            IngredientService ingredientService,
            CurrentUserService currentUserService) {
        this.productRepository = productRepository;
        this.ingredientService = ingredientService;
        this.currentUserService = currentUserService;
    }

    @Transactional(readOnly = true)
    public List<ProductDtos.ProductResponse> list(ProductStatus status, String query) {
        List<Product> products = (status != null)
                ? productRepository.findByStatusOrderByUpdatedAtDesc(status)
                : productRepository.findAllByOrderByUpdatedAtDesc();
        if (query != null && !query.isBlank()) {
            String q = query.trim().toLowerCase(Locale.ROOT);
            products = products.stream()
                    .filter(p -> p.getName().toLowerCase(Locale.ROOT).contains(q)
                            || p.getCode().toLowerCase(Locale.ROOT).contains(q)
                            || (p.getCategory() != null && p.getCategory().toLowerCase(Locale.ROOT).contains(q)))
                    .toList();
        }
        return products.stream().map(ProductDtos.ProductResponse::from).toList();
    }

    @Transactional(readOnly = true)
    public List<ProductDtos.ProductResponse> listValidatedProducts() {
        return productRepository.findByStatusOrderByValidatedAtDesc(ProductStatus.VALIDATED)
                .stream()
                .map(ProductDtos.ProductResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public Product getEntity(UUID id) {
        return productRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Produit introuvable : " + id));
    }

    @Transactional(readOnly = true)
    public ProductDtos.ProductResponse get(UUID id) {
        return ProductDtos.ProductResponse.from(getEntity(id));
    }

    @Transactional(readOnly = true)
    public List<ProductDtos.ProductResponse> getVersionHistory(UUID id) {
        Product product = getEntity(id);
        UUID rootId = product.getRootProductId() != null ? product.getRootProductId() : product.getId();
        List<Product> lineage = productRepository.findByRootProductIdOrderByVersionAsc(rootId);
        if (lineage.isEmpty()) {
            return List.of(ProductDtos.ProductResponse.from(product));
        }
        return lineage.stream().map(ProductDtos.ProductResponse::from).toList();
    }

    @Transactional
    public ProductDtos.ProductResponse create(ProductDtos.ProductRequest req) {
        User currentUser = currentUserService.requireCurrentUser();
        String code = (req.code() != null && !req.code().isBlank())
                ? req.code().trim().toUpperCase(Locale.ROOT)
                : generateCode(req.name(), 1);
        if (productRepository.existsByCodeIgnoreCase(code)) {
            throw new BusinessException("Un produit avec le code " + code + " existe déjà");
        }

        Product product = new Product();
        product.setCode(code);
        product.setName(req.name().trim());
        product.setVersion(1);
        product.setCategory(req.category());
        product.setDescription(req.description());
        product.setPreparationNotes(req.preparationNotes());
        product.setTargetWeightGrams(req.targetWeightGrams() != null ? req.targetWeightGrams() : new BigDecimal("100.00"));
        product.setStatus(ProductStatus.DRAFT);
        product.setCreatedBy(currentUser);

        attachIngredients(product, req.ingredients());
        Product saved = productRepository.save(product);
        saved.setRootProductId(saved.getId());
        return ProductDtos.ProductResponse.from(productRepository.save(saved));
    }

    @Transactional
    public ProductDtos.ProductResponse update(UUID id, ProductDtos.ProductRequest req) {
        Product product = getEntity(id);
        if (product.getStatus() == ProductStatus.VALIDATED) {
            throw new BusinessException("Un produit déjà dans « Produits OK » ne doit pas être modifié directement ; créez une nouvelle version (v" + (product.getVersion() + 1) + ")");
        }
        product.setName(req.name().trim());
        product.setCategory(req.category());
        product.setDescription(req.description());
        product.setPreparationNotes(req.preparationNotes());
        if (req.targetWeightGrams() != null) {
            product.setTargetWeightGrams(req.targetWeightGrams());
        }
        product.getIngredients().clear();
        productRepository.flush();
        attachIngredients(product, req.ingredients());
        return ProductDtos.ProductResponse.from(productRepository.save(product));
    }

    @Transactional
    public ProductDtos.ProductResponse createNewVersion(UUID parentId, ProductDtos.CreateVersionRequest req) {
        User currentUser = currentUserService.requireCurrentUser();
        Product parent = getEntity(parentId);
        UUID rootId = parent.getRootProductId() != null ? parent.getRootProductId() : parent.getId();
        int nextVersion = productRepository.findMaxVersionInLineage(rootId) + 1;

        Product vNext = new Product();
        String baseName = (req != null && req.name() != null && !req.name().isBlank())
                ? req.name().trim()
                : parent.getName();
        vNext.setCode(generateVersionCode(parent.getCode(), nextVersion));
        vNext.setName(baseName);
        vNext.setVersion(nextVersion);
        vNext.setRootProductId(rootId);
        vNext.setParentProductId(parent.getId());
        vNext.setIterationNotes(req != null ? req.iterationNotes() : null);
        vNext.setCategory(parent.getCategory());
        vNext.setDescription(req != null && req.description() != null ? req.description() : parent.getDescription());
        vNext.setPreparationNotes(req != null && req.preparationNotes() != null ? req.preparationNotes() : parent.getPreparationNotes());
        vNext.setTargetWeightGrams(req != null && req.targetWeightGrams() != null ? req.targetWeightGrams() : parent.getTargetWeightGrams());
        vNext.setStatus(ProductStatus.DRAFT);
        vNext.setCreatedBy(currentUser);

        if (req != null && req.ingredients() != null && !req.ingredients().isEmpty()) {
            attachIngredients(vNext, req.ingredients());
        } else {
            List<ProductDtos.ProductIngredientInput> copied = parent.getIngredients().stream()
                    .map(pi -> new ProductDtos.ProductIngredientInput(
                            pi.getIngredient().getId(),
                            pi.getQuantity(),
                            pi.getUnit(),
                            pi.getNotes()))
                    .toList();
            attachIngredients(vNext, copied);
        }

        return ProductDtos.ProductResponse.from(productRepository.save(vNext));
    }

    @Transactional
    public ProductDtos.ProductResponse validateProduct(UUID id, ProductDtos.ValidateProductRequest req) {
        User currentUser = currentUserService.requireCurrentUser();
        Product product = getEntity(id);
        product.setStatus(ProductStatus.VALIDATED);
        product.setValidatedAt(Instant.now());
        product.setValidatedBy(currentUser);
        if (req != null) {
            if (req.sourcePrototypeId() != null) {
                product.setValidatedFromPrototypeId(req.sourcePrototypeId());
            }
            if (req.validationNotes() != null) {
                product.setValidationNotes(req.validationNotes());
            }
        }
        return ProductDtos.ProductResponse.from(productRepository.save(product));
    }

    @Transactional
    public ProductDtos.ProductResponse rejectProduct(UUID id, String reason) {
        Product product = getEntity(id);
        product.setStatus(ProductStatus.REJECTED);
        if (reason != null && !reason.isBlank()) {
            product.setValidationNotes(reason);
        }
        return ProductDtos.ProductResponse.from(productRepository.save(product));
    }

    @Transactional
    public void delete(UUID id) {
        Product product = getEntity(id);
        product.setStatus(ProductStatus.ARCHIVED);
        productRepository.save(product);
    }

    private void attachIngredients(Product product, List<ProductDtos.ProductIngredientInput> inputs) {
        Set<UUID> seen = new HashSet<>();
        BigDecimal totalQty = inputs.stream()
                .map(ProductDtos.ProductIngredientInput::quantity)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        for (ProductDtos.ProductIngredientInput input : inputs) {
            if (!seen.add(input.ingredientId())) {
                throw new BusinessException("Un ingrédient est dupliqué dans la recette");
            }
            Ingredient ingredient = ingredientService.getEntity(input.ingredientId());
            ProductIngredient pi = new ProductIngredient();
            pi.setProduct(product);
            pi.setIngredient(ingredient);
            pi.setQuantity(input.quantity());
            pi.setUnit(input.unit() != null ? input.unit() : ingredient.getDefaultUnit());
            BigDecimal pct = totalQty.compareTo(BigDecimal.ZERO) > 0
                    ? input.quantity().multiply(new BigDecimal("100")).divide(totalQty, 2, RoundingMode.HALF_UP)
                    : BigDecimal.ZERO;
            pi.setPercentage(pct);
            pi.setNotes(input.notes());
            product.getIngredients().add(pi);
        }
    }

    private String generateCode(String name, int version) {
        String clean = name.replaceAll("[^A-Za-z0-9]", "").toUpperCase(Locale.ROOT);
        String prefix = clean.substring(0, Math.min(4, clean.length()));
        if (prefix.isEmpty()) prefix = "PRD";
        String suffix = UUID.randomUUID().toString().substring(0, 4).toUpperCase(Locale.ROOT);
        return "PRD-" + prefix + "-" + suffix + "-V" + version;
    }

    private String generateVersionCode(String parentCode, int nextVersion) {
        String base = parentCode.replaceAll("-V\\d+$", "");
        String candidate = base + "-V" + nextVersion;
        if (!productRepository.existsByCodeIgnoreCase(candidate)) {
            return candidate;
        }
        return base + "-V" + nextVersion + "-" + UUID.randomUUID().toString().substring(0, 3).toUpperCase(Locale.ROOT);
    }
}
