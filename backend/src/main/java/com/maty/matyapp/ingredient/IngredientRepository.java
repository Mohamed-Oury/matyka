package com.maty.matyapp.ingredient;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface IngredientRepository extends JpaRepository<Ingredient, UUID> {
    boolean existsByCodeIgnoreCase(String code);
    List<Ingredient> findByActiveTrueOrderByNameAsc();
    List<Ingredient> findByCategoryAndActiveTrueOrderByNameAsc(IngredientCategory category);
}
