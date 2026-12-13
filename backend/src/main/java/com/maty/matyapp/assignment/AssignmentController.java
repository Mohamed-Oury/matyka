package com.maty.matyapp.assignment;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1")
public class AssignmentController {

    private final AssignmentService assignmentService;

    public AssignmentController(AssignmentService assignmentService) {
        this.assignmentService = assignmentService;
    }

    @PostMapping("/prototypes/{prototypeId}/assignments")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public List<AssignmentDtos.AssignmentResponse> assignTesters(
            @PathVariable UUID prototypeId,
            @Valid @RequestBody AssignmentDtos.AssignTestersRequest req) {
        return assignmentService.assignTesters(prototypeId, req);
    }

    @GetMapping("/prototypes/{prototypeId}/assignments")
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR', 'SUPERVISOR')")
    public List<AssignmentDtos.AssignmentResponse> listForPrototype(@PathVariable UUID prototypeId) {
        return assignmentService.listForPrototype(prototypeId);
    }

    @GetMapping("/assignments/me")
    public List<AssignmentDtos.AssignmentResponse> myAssignments() {
        return assignmentService.listMyAssignments();
    }

    @GetMapping("/assignments/code/{accessCode}")
    public AssignmentDtos.AssignmentResponse getByCode(@PathVariable String accessCode) {
        return assignmentService.getByAccessCode(accessCode);
    }

    @PatchMapping("/assignments/{id}/status")
    public AssignmentDtos.AssignmentResponse updateStatus(
            @PathVariable UUID id,
            @Valid @RequestBody AssignmentDtos.UpdateAssignmentStatusRequest req) {
        return assignmentService.updateStatus(id, req.status());
    }
}
