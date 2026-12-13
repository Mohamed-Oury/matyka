package com.maty.matyapp.prototype;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface PrototypeRepository extends JpaRepository<Prototype, UUID> {
    boolean existsByCodeIgnoreCase(String code);
    List<Prototype> findAllByOrderByUpdatedAtDesc();
    List<Prototype> findByStatusOrderByUpdatedAtDesc(PrototypeStatus status);
}
