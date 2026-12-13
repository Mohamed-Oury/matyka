package com.maty.matyapp.assignment;

import com.maty.matyapp.prototype.Prototype;
import com.maty.matyapp.prototype.PrototypeProduct;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Set;
import java.util.UUID;

public final class AssignmentDtos {
    private AssignmentDtos() {}

    public record AssignTestersRequest(
            @NotEmpty List<UUID> testerIds,
            DeliveryChannel deliveryChannel,
            LocalDate dueDate,
            String notes
    ) {}

    public record UpdateAssignmentStatusRequest(
            @NotNull AssignmentStatus status
    ) {}

    public record SampleItemDto(
            UUID prototypeProductId,
            String sampleLabel,
            String displayName,
            String description,
            int displayOrder,
            boolean alreadyReviewed
    ) {}

    public record AssignmentResponse(
            UUID id,
            UUID prototypeId,
            String prototypeCode,
            String prototypeName,
            int prototypeVersion,
            boolean blindTest,
            UUID testerId,
            String testerName,
            String testerPhone,
            String accessCode,
            DeliveryChannel deliveryChannel,
            AssignmentStatus status,
            Instant sentAt,
            LocalDate dueDate,
            String notes,
            int totalSamples,
            int reviewedSamples,
            List<SampleItemDto> samples
    ) {
        public static AssignmentResponse from(PrototypeAssignment a, Set<UUID> reviewedPrototypeProductIds) {
            Prototype proto = a.getPrototype();
            List<SampleItemDto> samples = proto.getProducts().stream()
                    .map(pp -> toSample(pp, proto.isBlindTest(), reviewedPrototypeProductIds.contains(pp.getId())))
                    .toList();
            return new AssignmentResponse(
                    a.getId(),
                    proto.getId(),
                    proto.getCode(),
                    proto.getName(),
                    proto.getVersion(),
                    proto.isBlindTest(),
                    a.getTester().getId(),
                    a.getTester().getFullName(),
                    a.getTester().getPhone(),
                    a.getAccessCode(),
                    a.getDeliveryChannel(),
                    a.getStatus(),
                    a.getSentAt(),
                    a.getDueDate(),
                    a.getNotes(),
                    samples.size(),
                    (int) samples.stream().filter(SampleItemDto::alreadyReviewed).count(),
                    samples
            );
        }

        private static SampleItemDto toSample(PrototypeProduct pp, boolean blindTest, boolean reviewed) {
            String displayName = blindTest
                    ? pp.getSampleLabel()
                    : pp.getProduct().getName() + " (v" + pp.getProduct().getVersion() + ")";
            String desc = blindTest ? pp.getNotes() : pp.getProduct().getDescription();
            return new SampleItemDto(
                    pp.getId(),
                    pp.getSampleLabel(),
                    displayName,
                    desc,
                    pp.getDisplayOrder(),
                    reviewed
            );
        }
    }
}
