package com.maty.matyapp.prototype;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface PrototypeProductRepository extends JpaRepository<PrototypeProduct, UUID> {
    Optional<PrototypeProduct> findByIdAndPrototypeId(UUID id, UUID prototypeId);
}
