package com.maty.matyapp.assignment;

import com.maty.matyapp.common.BusinessException;
import com.maty.matyapp.common.ResourceNotFoundException;
import com.maty.matyapp.prototype.Prototype;
import com.maty.matyapp.prototype.PrototypeRepository;
import com.maty.matyapp.prototype.PrototypeStatus;
import com.maty.matyapp.review.ProductReview;
import com.maty.matyapp.review.ProductReviewRepository;
import com.maty.matyapp.security.CurrentUserService;
import com.maty.matyapp.user.User;
import com.maty.matyapp.user.UserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.Instant;
import java.util.*;
import java.util.stream.Collectors;

@Service
public class AssignmentService {

    private static final String CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    private static final SecureRandom RANDOM = new SecureRandom();

    private final PrototypeAssignmentRepository assignmentRepository;
    private final PrototypeRepository prototypeRepository;
    private final UserRepository userRepository;
    private final ProductReviewRepository reviewRepository;
    private final CurrentUserService currentUserService;

    public AssignmentService(
            PrototypeAssignmentRepository assignmentRepository,
            PrototypeRepository prototypeRepository,
            UserRepository userRepository,
            ProductReviewRepository reviewRepository,
            CurrentUserService currentUserService) {
        this.assignmentRepository = assignmentRepository;
        this.prototypeRepository = prototypeRepository;
        this.userRepository = userRepository;
        this.reviewRepository = reviewRepository;
        this.currentUserService = currentUserService;
    }

    @Transactional
    public List<AssignmentDtos.AssignmentResponse> assignTesters(UUID prototypeId, AssignmentDtos.AssignTestersRequest req) {
        Prototype prototype = prototypeRepository.findById(prototypeId)
                .orElseThrow(() -> new ResourceNotFoundException("Prototype introuvable : " + prototypeId));

        if (prototype.getProducts().isEmpty()) {
            throw new BusinessException("Ajoutez au moins un produit au prototype avant de le transmettre aux testeurs");
        }

        List<AssignmentDtos.AssignmentResponse> created = new ArrayList<>();
        for (UUID testerId : req.testerIds()) {
            if (assignmentRepository.existsByPrototypeIdAndTesterId(prototypeId, testerId)) {
                continue;
            }
            User tester = userRepository.findById(testerId)
                    .orElseThrow(() -> new ResourceNotFoundException("Testeur introuvable : " + testerId));

            PrototypeAssignment assignment = new PrototypeAssignment();
            assignment.setPrototype(prototype);
            assignment.setTester(tester);
            assignment.setAccessCode(generateUniqueAccessCode());
            assignment.setDeliveryChannel(req.deliveryChannel() != null ? req.deliveryChannel() : DeliveryChannel.BOTH);
            assignment.setStatus(AssignmentStatus.SENT);
            assignment.setSentAt(Instant.now());
            assignment.setDueDate(req.dueDate() != null ? req.dueDate() : prototype.getTargetEndDate());
            assignment.setNotes(req.notes());

            PrototypeAssignment saved = assignmentRepository.save(assignment);
            created.add(toResponse(saved));
        }

        if (prototype.getStatus() == PrototypeStatus.DRAFT || prototype.getStatus() == PrototypeStatus.READY) {
            prototype.setStatus(PrototypeStatus.IN_TESTING);
            prototypeRepository.save(prototype);
        }

        return created;
    }

    @Transactional(readOnly = true)
    public List<AssignmentDtos.AssignmentResponse> listForPrototype(UUID prototypeId) {
        return assignmentRepository.findByPrototypeIdOrderByCreatedAtAsc(prototypeId)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<AssignmentDtos.AssignmentResponse> listMyAssignments() {
        User user = currentUserService.requireCurrentUser();
        return assignmentRepository.findByTesterIdOrderByCreatedAtDesc(user.getId())
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public AssignmentDtos.AssignmentResponse getByAccessCode(String accessCode) {
        PrototypeAssignment assignment = assignmentRepository.findByAccessCodeIgnoreCase(accessCode.trim())
                .orElseThrow(() -> new ResourceNotFoundException("Code d'accès invalide : " + accessCode));
        return toResponse(assignment);
    }

    @Transactional
    public AssignmentDtos.AssignmentResponse updateStatus(UUID assignmentId, AssignmentStatus status) {
        PrototypeAssignment assignment = assignmentRepository.findById(assignmentId)
                .orElseThrow(() -> new ResourceNotFoundException("Transmission introuvable : " + assignmentId));
        assignment.setStatus(status);
        if (status == AssignmentStatus.SENT && assignment.getSentAt() == null) {
            assignment.setSentAt(Instant.now());
        }
        return toResponse(assignmentRepository.save(assignment));
    }

    private AssignmentDtos.AssignmentResponse toResponse(PrototypeAssignment a) {
        Set<UUID> reviewedIds = reviewRepository.findByAssignmentId(a.getId()).stream()
                .map(r -> r.getPrototypeProduct().getId())
                .collect(Collectors.toSet());
        return AssignmentDtos.AssignmentResponse.from(a, reviewedIds);
    }

    private String generateUniqueAccessCode() {
        for (int attempt = 0; attempt < 20; attempt++) {
            StringBuilder sb = new StringBuilder("MTY-");
            for (int i = 0; i < 6; i++) {
                sb.append(CODE_CHARS.charAt(RANDOM.nextInt(CODE_CHARS.length())));
            }
            String code = sb.toString();
            if (!assignmentRepository.existsByAccessCodeIgnoreCase(code)) {
                return code;
            }
        }
        return "MTY-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase(Locale.ROOT);
    }
}
