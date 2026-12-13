package com.maty.matyapp.product;

import com.maty.matyapp.ingredient.MeasurementUnit;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class ProductDtos {
    private ProductDtos() {}

    public record ProductIngredientInput(
            @NotNull UUID ingredientId,
            @NotNull @DecimalMin("0.001") BigDecimal quantity,
            MeasurementUnit unit,
            String notes
    ) {}

    public record ProductRequest(
            String code,
            @NotBlank String name,
            String category,
            String description,
            String preparationNotes,
            @DecimalMin("1.0") BigDecimal targetWeightGrams,
            @NotEmpty @Valid List<ProductIngredientInput> ingredients
    ) {}

    public record CreateVersionRequest(
            String name,
            String iterationNotes,
            String description,
            String preparationNotes,
            BigDecimal targetWeightGrams,
            @Valid List<ProductIngredientInput> ingredients
    ) {}

    public record ValidateProductRequest(
            UUID sourcePrototypeId,
            String validationNotes
    ) {}

    public record ProductIngredientResponse(
            UUID id,
            UUID ingredientId,
            String ingredientCode,
            String ingredientName,
            BigDecimal quantity,
            MeasurementUnit unit,
            BigDecimal percentage,
            BigDecimal lineCost,
            String notes
    ) {
        public static ProductIngredientResponse from(ProductIngredient pi) {
            BigDecimal unitCost = pi.getIngredient().getUnitCost() != null ? pi.getIngredient().getUnitCost() : BigDecimal.ZERO;
            BigDecimal lineCost = pi.getQuantity().multiply(unitCost).setScale(2, RoundingMode.HALF_UP);
            return new ProductIngredientResponse(
                    pi.getId(),
                    pi.getIngredient().getId(),
                    pi.getIngredient().getCode(),
                    pi.getIngredient().getName(),
                    pi.getQuantity(),
                    pi.getUnit(),
                    pi.getPercentage(),
                    lineCost,
                    pi.getNotes()
            );
        }
    }

    public record ProductResponse(
            UUID id,
            String code,
            String name,
            int version,
            UUID rootProductId,
            UUID parentProductId,
            String iterationNotes,
            String category,
            String description,
            String preparationNotes,
            BigDecimal targetWeightGrams,
            ProductStatus status,
            Instant validatedAt,
            String validatedByName,
            UUID validatedFromPrototypeId,
            String validationNotes,
            BigDecimal totalQuantity,
            BigDecimal estimatedCost,
            List<ProductIngredientResponse> ingredients,
            Instant createdAt,
            Instant updatedAt
    ) {
        public static ProductResponse from(Product p) {
            List<ProductIngredientResponse> items = p.getIngredients().stream()
                    .map(ProductIngredientResponse::from)
                    .toList();
            BigDecimal totalQty = p.getIngredients().stream()
                    .map(ProductIngredient::getQuantity)
                    .reduce(BigDecimal.ZERO, BigDecimal::add);
            BigDecimal cost = items.stream()
                    .map(ProductIngredientResponse::lineCost)
                    .reduce(BigDecimal.ZERO, BigDecimal::add)
                    .setScale(2, RoundingMode.HALF_UP);
            return new ProductResponse(
                    p.getId(),
                    p.getCode(),
                    p.getName(),
                    p.getVersion(),
                    p.getRootProductId(),
                    p.getParentProductId(),
                    p.getIterationNotes(),
                    p.getCategory(),
                    p.getDescription(),
                    p.getPreparationNotes(),
                    p.getTargetWeightGrams(),
                    p.getStatus(),
                    p.getValidatedAt(),
                    p.getValidatedBy() != null ? p.getValidatedBy().getFullName() : null,
                    p.getValidatedFromPrototypeId(),
                    p.getValidationNotes(),
                    totalQty,
                    cost,
                    items,
                    p.getCreatedAt(),
                    p.getUpdatedAt()
            );
        }
    }
}
