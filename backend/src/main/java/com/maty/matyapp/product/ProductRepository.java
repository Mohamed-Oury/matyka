package com.maty.matyapp.product;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.UUID;

public interface ProductRepository extends JpaRepository<Product, UUID> {
    boolean existsByCodeIgnoreCase(String code);
    List<Product> findAllByOrderByUpdatedAtDesc();
    List<Product> findByStatusOrderByUpdatedAtDesc(ProductStatus status);
    List<Product> findByStatusOrderByValidatedAtDesc(ProductStatus status);
    List<Product> findByRootProductIdOrderByVersionAsc(UUID rootProductId);

    @Query("SELECT COALESCE(MAX(p.version), 1) FROM Product p WHERE p.rootProductId = :rootId OR p.id = :rootId")
    int findMaxVersionInLineage(@Param("rootId") UUID rootId);
}
