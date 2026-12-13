package com.maty.matyapp.review;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface ProductReviewRepository extends JpaRepository<ProductReview, UUID> {
    List<ProductReview> findAllByOrderByUpdatedAtDesc();
    List<ProductReview> findByPrototypeProductPrototypeIdOrderByUpdatedAtDesc(UUID prototypeId);
    List<ProductReview> findByPrototypeProductId(UUID prototypeProductId);
    List<ProductReview> findByAssignmentId(UUID assignmentId);
    Optional<ProductReview> findByAssignmentIdAndPrototypeProductId(UUID assignmentId, UUID prototypeProductId);
    long countByAssignmentId(UUID assignmentId);
}
