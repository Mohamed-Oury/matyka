package com.maty.matyapp.review;

import com.maty.matyapp.assignment.AssignmentStatus;
import com.maty.matyapp.assignment.PrototypeAssignment;
import com.maty.matyapp.assignment.PrototypeAssignmentRepository;
import com.maty.matyapp.common.BusinessException;
import com.maty.matyapp.common.ResourceNotFoundException;
import com.maty.matyapp.prototype.Prototype;
import com.maty.matyapp.prototype.PrototypeProduct;
import com.maty.matyapp.prototype.PrototypeProductRepository;
import com.maty.matyapp.prototype.PrototypeRepository;
import com.maty.matyapp.prototype.PrototypeStatus;
import com.maty.matyapp.security.CurrentUserService;
import com.maty.matyapp.user.User;
import com.maty.matyapp.user.UserRole;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
public class ReviewService {

    private final ProductReviewRepository reviewRepository;
    private final PrototypeAssignmentRepository assignmentRepository;
    private final PrototypeProductRepository prototypeProductRepository;
    private final PrototypeRepository prototypeRepository;
    private final CurrentUserService currentUserService;

    public ReviewService(
            ProductReviewRepository reviewRepository,
            PrototypeAssignmentRepository assignmentRepository,
            PrototypeProductRepository prototypeProductRepository,
            PrototypeRepository prototypeRepository,
            CurrentUserService currentUserService) {
        this.reviewRepository = reviewRepository;
        this.assignmentRepository = assignmentRepository;
        this.prototypeProductRepository = prototypeProductRepository;
        this.prototypeRepository = prototypeRepository;
        this.currentUserService = currentUserService;
    }

    @Transactional
    public ReviewDtos.ReviewResponse submitForAssignment(UUID assignmentId, ReviewDtos.ReviewRequest req) {
        User currentUser = currentUserService.requireCurrentUser();
        PrototypeAssignment assignment = assignmentRepository.findById(assignmentId)
                .orElseThrow(() -> new ResourceNotFoundException("Transmission introuvable : " + assignmentId));

        if (currentUser.getRole() == UserRole.TESTER && !assignment.getTester().getId().equals(currentUser.getId())) {
            throw new BusinessException("Vous ne pouvez pas soumettre un avis pour un autre testeur");
        }
        return upsertReview(assignment, req);
    }

    @Transactional
    public ReviewDtos.ReviewResponse submitByAccessCode(String accessCode, ReviewDtos.ReviewRequest req) {
        PrototypeAssignment assignment = assignmentRepository.findByAccessCodeIgnoreCase(accessCode.trim())
                .orElseThrow(() -> new ResourceNotFoundException("Code d'accès invalide : " + accessCode));
        return upsertReview(assignment, req);
    }

    @Transactional(readOnly = true)
    public List<ReviewDtos.ReviewResponse> listAll() {
        return reviewRepository.findAllByOrderByUpdatedAtDesc()
                .stream()
                .map(ReviewDtos.ReviewResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<ReviewDtos.ReviewResponse> listForPrototype(UUID prototypeId) {
        return reviewRepository.findByPrototypeProductPrototypeIdOrderByUpdatedAtDesc(prototypeId)
                .stream()
                .map(ReviewDtos.ReviewResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public ReviewDtos.PrototypeAnalyticsResponse getPrototypeAnalytics(UUID prototypeId) {
        Prototype proto = prototypeRepository.findById(prototypeId)
                .orElseThrow(() -> new ResourceNotFoundException("Prototype introuvable : " + prototypeId));

        List<PrototypeAssignment> assignments = assignmentRepository.findByPrototypeIdOrderByCreatedAtAsc(prototypeId);
        int completedCount = (int) assignments.stream()
                .filter(a -> a.getStatus() == AssignmentStatus.COMPLETED)
                .count();

        int totalReviews = 0;
        List<ReviewDtos.ProductAnalyticsDto> productStats = new java.util.ArrayList<>();

        for (PrototypeProduct pp : proto.getProducts()) {
            List<ProductReview> reviews = reviewRepository.findByPrototypeProductId(pp.getId());
            totalReviews += reviews.size();

            double avgOverall = avg(reviews.stream().mapToInt(ProductReview::getOverallRating).toArray());
            double avgAroma = avg(reviews.stream().mapToInt(ProductReview::getAromaRating).toArray());
            double avgTaste = avg(reviews.stream().mapToInt(ProductReview::getTasteRating).toArray());
            double avgSpice = avg(reviews.stream().mapToInt(ProductReview::getSpiceLevelRating).toArray());
            double avgVisual = avg(reviews.stream().mapToInt(ProductReview::getVisualRating).toArray());
            double avgTexture = avg(reviews.stream().mapToInt(ProductReview::getTextureRating).toArray());

            long yesCount = reviews.stream().filter(r -> r.getPurchaseIntent() == PurchaseIntent.YES).count();
            long maybeCount = reviews.stream().filter(r -> r.getPurchaseIntent() == PurchaseIntent.MAYBE).count();
            long noCount = reviews.stream().filter(r -> r.getPurchaseIntent() == PurchaseIntent.NO).count();

            List<String> suggestions = reviews.stream()
                    .map(ProductReview::getSuggestions)
                    .filter(s -> s != null && !s.isBlank())
                    .toList();

            productStats.add(new ReviewDtos.ProductAnalyticsDto(
                    pp.getId(),
                    pp.getProduct().getId(),
                    pp.getProduct().getCode(),
                    pp.getProduct().getName(),
                    pp.getProduct().getVersion(),
                    pp.getProduct().getStatus(),
                    pp.getSampleLabel(),
                    pp.getDecision(),
                    reviews.size(),
                    avgOverall,
                    avgAroma,
                    avgTaste,
                    avgSpice,
                    avgVisual,
                    avgTexture,
                    yesCount,
                    maybeCount,
                    noCount,
                    suggestions,
                    reviews.stream().map(ReviewDtos.ReviewResponse::from).toList()
            ));
        }

        return new ReviewDtos.PrototypeAnalyticsResponse(
                proto.getId(),
                proto.getCode(),
                proto.getName(),
                proto.getVersion(),
                assignments.size(),
                completedCount,
                totalReviews,
                productStats
        );
    }

    private ReviewDtos.ReviewResponse upsertReview(PrototypeAssignment assignment, ReviewDtos.ReviewRequest req) {
        UUID prototypeId = assignment.getPrototype().getId();
        PrototypeProduct pp = prototypeProductRepository.findByIdAndPrototypeId(req.prototypeProductId(), prototypeId)
                .orElseThrow(() -> new BusinessException("Ce produit n'appartient pas au prototype transmis"));

        ProductReview review = reviewRepository
                .findByAssignmentIdAndPrototypeProductId(assignment.getId(), pp.getId())
                .orElseGet(ProductReview::new);

        review.setAssignment(assignment);
        review.setPrototypeProduct(pp);
        review.setTester(assignment.getTester());
        review.setOverallRating(req.overallRating());
        review.setAromaRating(req.aromaRating());
        review.setTasteRating(req.tasteRating());
        review.setSpiceLevelRating(req.spiceLevelRating());
        review.setVisualRating(req.visualRating());
        review.setTextureRating(req.textureRating());
        review.setPurchaseIntent(req.purchaseIntent());
        review.setStrengths(req.strengths());
        review.setWeaknesses(req.weaknesses());
        review.setSuggestions(req.suggestions());
        review.setGeneralComment(req.generalComment());

        ProductReview saved = reviewRepository.save(review);

        // Update assignment progress automatically
        long reviewedCount = reviewRepository.countByAssignmentId(assignment.getId());
        int totalSamples = assignment.getPrototype().getProducts().size();
        if (reviewedCount >= totalSamples && totalSamples > 0) {
            assignment.setStatus(AssignmentStatus.COMPLETED);
        } else {
            assignment.setStatus(AssignmentStatus.IN_PROGRESS);
        }
        assignmentRepository.save(assignment);

        // Update prototype status to EVALUATED if all assignments are completed
        Prototype proto = assignment.getPrototype();
        List<PrototypeAssignment> all = assignmentRepository.findByPrototypeIdOrderByCreatedAtAsc(prototypeId);
        if (!all.isEmpty() && all.stream().allMatch(a -> a.getStatus() == AssignmentStatus.COMPLETED)) {
            if (proto.getStatus() == PrototypeStatus.IN_TESTING) {
                proto.setStatus(PrototypeStatus.EVALUATED);
                prototypeRepository.save(proto);
            }
        }

        return ReviewDtos.ReviewResponse.from(saved);
    }

    private double avg(int[] values) {
        if (values.length == 0) return 0.0;
        double sum = 0;
        for (int v : values) sum += v;
        return Math.round((sum / values.length) * 100.0) / 100.0;
    }
}
