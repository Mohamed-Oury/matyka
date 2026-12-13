package com.maty.matyapp.ingredient;

import com.maty.matyapp.common.BusinessException;
import com.maty.matyapp.common.ResourceNotFoundException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

@Service
public class IngredientService {

    private final IngredientRepository ingredientRepository;

    public IngredientService(IngredientRepository ingredientRepository) {
        this.ingredientRepository = ingredientRepository;
    }

    public List<IngredientDtos.IngredientResponse> list(IngredientCategory category, String query) {
        List<Ingredient> list = (category != null)
                ? ingredientRepository.findByCategoryAndActiveTrueOrderByNameAsc(category)
                : ingredientRepository.findByActiveTrueOrderByNameAsc();

        if (query != null && !query.isBlank()) {
            String q = query.trim().toLowerCase(Locale.ROOT);
            list = list.stream()
                    .filter(i -> i.getName().toLowerCase(Locale.ROOT).contains(q)
                            || i.getCode().toLowerCase(Locale.ROOT).contains(q)
                            || (i.getAromaticNotes() != null && i.getAromaticNotes().toLowerCase(Locale.ROOT).contains(q)))
                    .toList();
        }
        return list.stream().map(IngredientDtos.IngredientResponse::from).toList();
    }

    public Ingredient getEntity(UUID id) {
        return ingredientRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Ingrédient introuvable : " + id));
    }

    public IngredientDtos.IngredientResponse get(UUID id) {
        return IngredientDtos.IngredientResponse.from(getEntity(id));
    }

    @Transactional
    public IngredientDtos.IngredientResponse create(IngredientDtos.IngredientRequest req) {
        String code = (req.code() != null && !req.code().isBlank())
                ? req.code().trim().toUpperCase(Locale.ROOT)
                : generateCode(req.name());

        if (ingredientRepository.existsByCodeIgnoreCase(code)) {
            throw new BusinessException("Un ingrédient avec le code " + code + " existe déjà");
        }

        Ingredient entity = new Ingredient();
        entity.setCode(code);
        applyFields(entity, req);
        return IngredientDtos.IngredientResponse.from(ingredientRepository.save(entity));
    }

    @Transactional
    public IngredientDtos.IngredientResponse update(UUID id, IngredientDtos.IngredientRequest req) {
        Ingredient entity = getEntity(id);
        if (req.code() != null && !req.code().isBlank() && !req.code().equalsIgnoreCase(entity.getCode())) {
            String newCode = req.code().trim().toUpperCase(Locale.ROOT);
            if (ingredientRepository.existsByCodeIgnoreCase(newCode)) {
                throw new BusinessException("Le code ingrédient " + newCode + " est déjà utilisé");
            }
            entity.setCode(newCode);
        }
        applyFields(entity, req);
        return IngredientDtos.IngredientResponse.from(ingredientRepository.save(entity));
    }

    @Transactional
    public void archive(UUID id) {
        Ingredient entity = getEntity(id);
        entity.setActive(false);
        ingredientRepository.save(entity);
    }

    private void applyFields(Ingredient entity, IngredientDtos.IngredientRequest req) {
        entity.setName(req.name().trim());
        entity.setCategory(req.category());
        entity.setOrigin(req.origin());
        entity.setSupplier(req.supplier());
        entity.setDefaultUnit(req.defaultUnit() != null ? req.defaultUnit() : MeasurementUnit.G);
        entity.setUnitCost(req.unitCost() != null ? req.unitCost() : BigDecimal.ZERO);
        entity.setAromaticNotes(req.aromaticNotes());
        entity.setAllergens(req.allergens());
        entity.setStockQuantity(req.stockQuantity() != null ? req.stockQuantity() : BigDecimal.ZERO);
    }

    private String generateCode(String name) {
        String clean = name.replaceAll("[^A-Za-z0-9]", "").toUpperCase(Locale.ROOT);
        String prefix = clean.substring(0, Math.min(4, clean.length()));
        if (prefix.isEmpty()) prefix = "ING";
        String suffix = UUID.randomUUID().toString().substring(0, 4).toUpperCase(Locale.ROOT);
        return "ING-" + prefix + "-" + suffix;
    }
}
