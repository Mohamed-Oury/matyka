package com.maty.matyapp.review;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1")
public class ReviewController {

    private final ReviewService reviewService;

    public ReviewController(ReviewService reviewService) {
        this.reviewService = reviewService;
    }

    @PostMapping("/assignments/{assignmentId}/reviews")
    @ResponseStatus(HttpStatus.CREATED)
    public ReviewDtos.ReviewResponse submitForAssignment(
            @PathVariable UUID assignmentId,
            @Valid @RequestBody ReviewDtos.ReviewRequest req) {
        return reviewService.submitForAssignment(assignmentId, req);
    }

    @PostMapping("/assignments/code/{accessCode}/reviews")
    @ResponseStatus(HttpStatus.CREATED)
    public ReviewDtos.ReviewResponse submitByCode(
            @PathVariable String accessCode,
            @Valid @RequestBody ReviewDtos.ReviewRequest req) {
        return reviewService.submitByAccessCode(accessCode, req);
    }

    @GetMapping("/reviews")
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR', 'SUPERVISOR')")
    public List<ReviewDtos.ReviewResponse> listAll() {
        return reviewService.listAll();
    }

    @GetMapping("/prototypes/{prototypeId}/reviews")
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR', 'SUPERVISOR')")
    public List<ReviewDtos.ReviewResponse> listForPrototype(@PathVariable UUID prototypeId) {
        return reviewService.listForPrototype(prototypeId);
    }

    @GetMapping("/prototypes/{prototypeId}/analytics")
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR', 'SUPERVISOR')")
    public ReviewDtos.PrototypeAnalyticsResponse getAnalytics(@PathVariable UUID prototypeId) {
        return reviewService.getPrototypeAnalytics(prototypeId);
    }
}
