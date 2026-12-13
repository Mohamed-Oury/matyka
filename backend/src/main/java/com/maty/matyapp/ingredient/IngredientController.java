package com.maty.matyapp.ingredient;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/ingredients")
public class IngredientController {

    private final IngredientService ingredientService;

    public IngredientController(IngredientService ingredientService) {
        this.ingredientService = ingredientService;
    }

    @GetMapping
    public List<IngredientDtos.IngredientResponse> list(
            @RequestParam(required = false) IngredientCategory category,
            @RequestParam(required = false) String q) {
        return ingredientService.list(category, q);
    }

    @GetMapping("/{id}")
    public IngredientDtos.IngredientResponse get(@PathVariable UUID id) {
        return ingredientService.get(id);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public IngredientDtos.IngredientResponse create(@Valid @RequestBody IngredientDtos.IngredientRequest req) {
        return ingredientService.create(req);
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public IngredientDtos.IngredientResponse update(
            @PathVariable UUID id,
            @Valid @RequestBody IngredientDtos.IngredientRequest req) {
        return ingredientService.update(id, req);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public void delete(@PathVariable UUID id) {
        ingredientService.archive(id);
    }
}
