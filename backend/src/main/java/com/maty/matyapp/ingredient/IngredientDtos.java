package com.maty.matyapp.ingredient;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public final class IngredientDtos {
    private IngredientDtos() {}

    public record IngredientRequest(
            String code,
            @NotBlank String name,
            @NotNull IngredientCategory category,
            String origin,
            String supplier,
            MeasurementUnit defaultUnit,
            @DecimalMin("0.0") BigDecimal unitCost,
            String aromaticNotes,
            String allergens,
            @DecimalMin("0.0") BigDecimal stockQuantity
    ) {}

    public record IngredientResponse(
            UUID id,
            String code,
            String name,
            IngredientCategory category,
            String origin,
            String supplier,
            MeasurementUnit defaultUnit,
            BigDecimal unitCost,
            String aromaticNotes,
            String allergens,
            BigDecimal stockQuantity,
            boolean active,
            Instant createdAt,
            Instant updatedAt
    ) {
        public static IngredientResponse from(Ingredient i) {
            return new IngredientResponse(
                    i.getId(),
                    i.getCode(),
                    i.getName(),
                    i.getCategory(),
                    i.getOrigin(),
                    i.getSupplier(),
                    i.getDefaultUnit(),
                    i.getUnitCost(),
                    i.getAromaticNotes(),
                    i.getAllergens(),
                    i.getStockQuantity(),
                    i.isActive(),
                    i.getCreatedAt(),
                    i.getUpdatedAt()
            );
        }
    }
}
