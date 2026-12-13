package com.maty.matyapp.prototype;

import com.maty.matyapp.product.ProductStatus;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public final class PrototypeDtos {
    private PrototypeDtos() {}

    public record PrototypeProductInput(
            @NotNull UUID productId,
            String sampleLabel,
            Integer displayOrder,
            String notes
    ) {}

    public record PrototypeRequest(
            String code,
            @NotBlank String name,
            String objective,
            String description,
            Boolean blindTest,
            LocalDate targetEndDate,
            @NotEmpty @Valid List<PrototypeProductInput> products
    ) {}

    public record CreatePrototypeVersionRequest(
            String name,
            String iterationNotes,
            String objective,
            String description,
            Boolean blindTest,
            LocalDate targetEndDate,
            Boolean copyPreviousTesters,
            @Valid List<PrototypeProductInput> products
    ) {}

    public record PrototypeStatusUpdateRequest(
            @NotNull PrototypeStatus status
    ) {}

    public record PrototypeProductDecisionRequest(
            @NotNull PrototypeProductDecision decision,
            String notes
    ) {}

    public record PrototypeProductResponse(
            UUID id,
            UUID productId,
            String productCode,
            String productName,
            int productVersion,
            ProductStatus productStatus,
            String sampleLabel,
            int displayOrder,
            PrototypeProductDecision decision,
            String notes
    ) {
        public static PrototypeProductResponse from(PrototypeProduct pp) {
            return new PrototypeProductResponse(
                    pp.getId(),
                    pp.getProduct().getId(),
                    pp.getProduct().getCode(),
                    pp.getProduct().getName(),
                    pp.getProduct().getVersion(),
                    pp.getProduct().getStatus(),
                    pp.getSampleLabel(),
                    pp.getDisplayOrder(),
                    pp.getDecision(),
                    pp.getNotes()
            );
        }
    }

    public record PrototypeResponse(
            UUID id,
            String code,
            String name,
            int version,
            UUID parentPrototypeId,
            String iterationNotes,
            String objective,
            String description,
            boolean blindTest,
            PrototypeStatus status,
            LocalDate targetEndDate,
            int assignmentCount,
            List<PrototypeProductResponse> products,
            Instant createdAt,
            Instant updatedAt
    ) {
        public static PrototypeResponse from(Prototype p, int assignmentCount) {
            return new PrototypeResponse(
                    p.getId(),
                    p.getCode(),
                    p.getName(),
                    p.getVersion(),
                    p.getParentPrototypeId(),
                    p.getIterationNotes(),
                    p.getObjective(),
                    p.getDescription(),
                    p.isBlindTest(),
                    p.getStatus(),
                    p.getTargetEndDate(),
                    assignmentCount,
                    p.getProducts().stream().map(PrototypeProductResponse::from).toList(),
                    p.getCreatedAt(),
                    p.getUpdatedAt()
            );
        }
    }
}
