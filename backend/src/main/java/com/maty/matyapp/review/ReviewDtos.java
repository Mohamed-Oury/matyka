package com.maty.matyapp.review;

import com.maty.matyapp.product.ProductStatus;
import com.maty.matyapp.prototype.PrototypeProductDecision;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class ReviewDtos {
    private ReviewDtos() {}

    public record ReviewRequest(
            @NotNull UUID prototypeProductId,
            @Min(1) @Max(5) short overallRating,
            @Min(1) @Max(5) short aromaRating,
            @Min(1) @Max(5) short tasteRating,
            @Min(1) @Max(5) short spiceLevelRating,
            @Min(1) @Max(5) short visualRating,
            @Min(1) @Max(5) short textureRating,
            @NotNull PurchaseIntent purchaseIntent,
            String strengths,
            String weaknesses,
            String suggestions,
            String generalComment
    ) {}

    public record ReviewResponse(
            UUID id,
            UUID assignmentId,
            UUID prototypeProductId,
            String sampleLabel,
            UUID productId,
            String productName,
            int productVersion,
            UUID testerId,
            String testerName,
            short overallRating,
            short aromaRating,
            short tasteRating,
            short spiceLevelRating,
            short visualRating,
            short textureRating,
            PurchaseIntent purchaseIntent,
            String strengths,
            String weaknesses,
            String suggestions,
            String generalComment,
            Instant createdAt,
            Instant updatedAt
    ) {
        public static ReviewResponse from(ProductReview r) {
            return new ReviewResponse(
                    r.getId(),
                    r.getAssignment().getId(),
                    r.getPrototypeProduct().getId(),
                    r.getPrototypeProduct().getSampleLabel(),
                    r.getPrototypeProduct().getProduct().getId(),
                    r.getPrototypeProduct().getProduct().getName(),
                    r.getPrototypeProduct().getProduct().getVersion(),
                    r.getTester().getId(),
                    r.getTester().getFullName(),
                    r.getOverallRating(),
                    r.getAromaRating(),
                    r.getTasteRating(),
                    r.getSpiceLevelRating(),
                    r.getVisualRating(),
                    r.getTextureRating(),
                    r.getPurchaseIntent(),
                    r.getStrengths(),
                    r.getWeaknesses(),
                    r.getSuggestions(),
                    r.getGeneralComment(),
                    r.getCreatedAt(),
                    r.getUpdatedAt()
            );
        }
    }

    public record ProductAnalyticsDto(
            UUID prototypeProductId,
            UUID productId,
            String productCode,
            String productName,
            int productVersion,
            ProductStatus productStatus,
            String sampleLabel,
            PrototypeProductDecision decision,
            int reviewCount,
            double avgOverall,
            double avgAroma,
            double avgTaste,
            double avgSpiceLevel,
            double avgVisual,
            double avgTexture,
            long purchaseYesCount,
            long purchaseMaybeCount,
            long purchaseNoCount,
            List<String> suggestions,
            List<ReviewResponse> reviews
    ) {}

    public record PrototypeAnalyticsResponse(
            UUID prototypeId,
            String prototypeCode,
            String prototypeName,
            int prototypeVersion,
            int totalAssignments,
            int completedAssignments,
            int totalReviews,
            List<ProductAnalyticsDto> products
    ) {}
}
