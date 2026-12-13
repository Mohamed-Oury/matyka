package com.maty.matyapp.prototype;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/prototypes")
public class PrototypeController {

    private final PrototypeService prototypeService;

    public PrototypeController(PrototypeService prototypeService) {
        this.prototypeService = prototypeService;
    }

    @GetMapping
    public List<PrototypeDtos.PrototypeResponse> list(@RequestParam(required = false) PrototypeStatus status) {
        return prototypeService.list(status);
    }

    @GetMapping("/{id}")
    public PrototypeDtos.PrototypeResponse get(@PathVariable UUID id) {
        return prototypeService.get(id);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public PrototypeDtos.PrototypeResponse create(@Valid @RequestBody PrototypeDtos.PrototypeRequest req) {
        return prototypeService.create(req);
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public PrototypeDtos.PrototypeResponse update(
            @PathVariable UUID id,
            @Valid @RequestBody PrototypeDtos.PrototypeRequest req) {
        return prototypeService.update(id, req);
    }

    @PatchMapping("/{id}/status")
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public PrototypeDtos.PrototypeResponse updateStatus(
            @PathVariable UUID id,
            @Valid @RequestBody PrototypeDtos.PrototypeStatusUpdateRequest req) {
        return prototypeService.updateStatus(id, req.status());
    }

    @PostMapping("/{id}/new-version")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public PrototypeDtos.PrototypeResponse createNewVersion(
            @PathVariable UUID id,
            @Valid @RequestBody(required = false) PrototypeDtos.CreatePrototypeVersionRequest req) {
        return prototypeService.createNewVersion(id, req);
    }

    @PostMapping("/{id}/products/{prototypeProductId}/decision")
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public PrototypeDtos.PrototypeProductResponse decideProduct(
            @PathVariable UUID id,
            @PathVariable UUID prototypeProductId,
            @Valid @RequestBody PrototypeDtos.PrototypeProductDecisionRequest req) {
        return prototypeService.recordDecision(id, prototypeProductId, req);
    }
}
