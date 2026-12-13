package com.maty.matyapp.product;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/products")
public class ProductController {

    private final ProductService productService;

    public ProductController(ProductService productService) {
        this.productService = productService;
    }

    @GetMapping
    public List<ProductDtos.ProductResponse> list(
            @RequestParam(required = false) ProductStatus status,
            @RequestParam(required = false) String q) {
        return productService.list(status, q);
    }

    @GetMapping("/validated")
    public List<ProductDtos.ProductResponse> listValidated() {
        return productService.listValidatedProducts();
    }

    @GetMapping("/{id}")
    public ProductDtos.ProductResponse get(@PathVariable UUID id) {
        return productService.get(id);
    }

    @GetMapping("/{id}/versions")
    public List<ProductDtos.ProductResponse> versions(@PathVariable UUID id) {
        return productService.getVersionHistory(id);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public ProductDtos.ProductResponse create(@Valid @RequestBody ProductDtos.ProductRequest req) {
        return productService.create(req);
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public ProductDtos.ProductResponse update(
            @PathVariable UUID id,
            @Valid @RequestBody ProductDtos.ProductRequest req) {
        return productService.update(id, req);
    }

    @PostMapping("/{id}/new-version")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public ProductDtos.ProductResponse createNewVersion(
            @PathVariable UUID id,
            @Valid @RequestBody(required = false) ProductDtos.CreateVersionRequest req) {
        return productService.createNewVersion(id, req);
    }

    @PostMapping("/{id}/validate")
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR', 'SUPERVISOR')")
    public ProductDtos.ProductResponse validate(
            @PathVariable UUID id,
            @RequestBody(required = false) ProductDtos.ValidateProductRequest req) {
        return productService.validateProduct(id, req);
    }

    @PostMapping("/{id}/reject")
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR', 'SUPERVISOR')")
    public ProductDtos.ProductResponse reject(
            @PathVariable UUID id,
            @RequestBody(required = false) Map<String, String> body) {
        String reason = body != null ? body.get("reason") : null;
        return productService.rejectProduct(id, reason);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public void archive(@PathVariable UUID id) {
        productService.delete(id);
    }
}
