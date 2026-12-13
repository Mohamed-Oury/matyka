package com.maty.matyapp.assignment;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface PrototypeAssignmentRepository extends JpaRepository<PrototypeAssignment, UUID> {
    List<PrototypeAssignment> findByPrototypeIdOrderByCreatedAtAsc(UUID prototypeId);
    List<PrototypeAssignment> findByTesterIdOrderByCreatedAtDesc(UUID testerId);
    Optional<PrototypeAssignment> findByAccessCodeIgnoreCase(String accessCode);
    boolean existsByPrototypeIdAndTesterId(UUID prototypeId, UUID testerId);
    boolean existsByAccessCodeIgnoreCase(String accessCode);
}
