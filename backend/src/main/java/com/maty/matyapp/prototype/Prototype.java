package com.maty.matyapp.prototype;

import com.maty.matyapp.user.User;
import jakarta.persistence.*;

import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Entity
@Table(name = "prototypes")
public class Prototype {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(nullable = false, unique = true, length = 60)
    private String code;

    @Column(nullable = false, length = 180)
    private String name;

    @Column(nullable = false)
    private int version = 1;

    @Column(name = "parent_prototype_id")
    private UUID parentPrototypeId;

    @Column(name = "iteration_notes", columnDefinition = "TEXT")
    private String iterationNotes;

    @Column(columnDefinition = "TEXT")
    private String objective;

    @Column(columnDefinition = "TEXT")
    private String description;

    @Column(name = "blind_test", nullable = false)
    private boolean blindTest = false;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 30)
    private PrototypeStatus status = PrototypeStatus.DRAFT;

    @Column(name = "target_end_date")
    private LocalDate targetEndDate;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "created_by")
    private User createdBy;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt = Instant.now();

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt = Instant.now();

    @OneToMany(mappedBy = "prototype", cascade = CascadeType.ALL, orphanRemoval = true)
    @OrderBy("displayOrder ASC")
    private List<PrototypeProduct> products = new ArrayList<>();

    @PreUpdate
    public void preUpdate() {
        this.updatedAt = Instant.now();
    }

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public String getCode() { return code; }
    public void setCode(String code) { this.code = code; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public int getVersion() { return version; }
    public void setVersion(int version) { this.version = version; }

    public UUID getParentPrototypeId() { return parentPrototypeId; }
    public void setParentPrototypeId(UUID parentPrototypeId) { this.parentPrototypeId = parentPrototypeId; }

    public String getIterationNotes() { return iterationNotes; }
    public void setIterationNotes(String iterationNotes) { this.iterationNotes = iterationNotes; }

    public String getObjective() { return objective; }
    public void setObjective(String objective) { this.objective = objective; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }

    public boolean isBlindTest() { return blindTest; }
    public void setBlindTest(boolean blindTest) { this.blindTest = blindTest; }

    public PrototypeStatus getStatus() { return status; }
    public void setStatus(PrototypeStatus status) { this.status = status; }

    public LocalDate getTargetEndDate() { return targetEndDate; }
    public void setTargetEndDate(LocalDate targetEndDate) { this.targetEndDate = targetEndDate; }

    public User getCreatedBy() { return createdBy; }
    public void setCreatedBy(User createdBy) { this.createdBy = createdBy; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }

    public Instant getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Instant updatedAt) { this.updatedAt = updatedAt; }

    public List<PrototypeProduct> getProducts() { return products; }
    public void setProducts(List<PrototypeProduct> products) { this.products = products; }
}
