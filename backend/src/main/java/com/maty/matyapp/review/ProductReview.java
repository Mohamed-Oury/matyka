package com.maty.matyapp.review;

import com.maty.matyapp.assignment.PrototypeAssignment;
import com.maty.matyapp.prototype.PrototypeProduct;
import com.maty.matyapp.user.User;
import jakarta.persistence.*;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "product_reviews")
public class ProductReview {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "assignment_id", nullable = false)
    private PrototypeAssignment assignment;

    @ManyToOne(fetch = FetchType.EAGER, optional = false)
    @JoinColumn(name = "prototype_product_id", nullable = false)
    private PrototypeProduct prototypeProduct;

    @ManyToOne(fetch = FetchType.EAGER, optional = false)
    @JoinColumn(name = "tester_id", nullable = false)
    private User tester;

    @Column(name = "overall_rating", nullable = false)
    private short overallRating;

    @Column(name = "aroma_rating", nullable = false)
    private short aromaRating;

    @Column(name = "taste_rating", nullable = false)
    private short tasteRating;

    @Column(name = "spice_level_rating", nullable = false)
    private short spiceLevelRating;

    @Column(name = "visual_rating", nullable = false)
    private short visualRating;

    @Column(name = "texture_rating", nullable = false)
    private short textureRating;

    @Enumerated(EnumType.STRING)
    @Column(name = "purchase_intent", nullable = false, length = 20)
    private PurchaseIntent purchaseIntent;

    @Column(columnDefinition = "TEXT")
    private String strengths;

    @Column(columnDefinition = "TEXT")
    private String weaknesses;

    @Column(columnDefinition = "TEXT")
    private String suggestions;

    @Column(name = "general_comment", columnDefinition = "TEXT")
    private String generalComment;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt = Instant.now();

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt = Instant.now();

    @PreUpdate
    public void preUpdate() {
        this.updatedAt = Instant.now();
    }

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public PrototypeAssignment getAssignment() { return assignment; }
    public void setAssignment(PrototypeAssignment assignment) { this.assignment = assignment; }

    public PrototypeProduct getPrototypeProduct() { return prototypeProduct; }
    public void setPrototypeProduct(PrototypeProduct prototypeProduct) { this.prototypeProduct = prototypeProduct; }

    public User getTester() { return tester; }
    public void setTester(User tester) { this.tester = tester; }

    public short getOverallRating() { return overallRating; }
    public void setOverallRating(short overallRating) { this.overallRating = overallRating; }

    public short getAromaRating() { return aromaRating; }
    public void setAromaRating(short aromaRating) { this.aromaRating = aromaRating; }

    public short getTasteRating() { return tasteRating; }
    public void setTasteRating(short tasteRating) { this.tasteRating = tasteRating; }

    public short getSpiceLevelRating() { return spiceLevelRating; }
    public void setSpiceLevelRating(short spiceLevelRating) { this.spiceLevelRating = spiceLevelRating; }

    public short getVisualRating() { return visualRating; }
    public void setVisualRating(short visualRating) { this.visualRating = visualRating; }

    public short getTextureRating() { return textureRating; }
    public void setTextureRating(short textureRating) { this.textureRating = textureRating; }

    public PurchaseIntent getPurchaseIntent() { return purchaseIntent; }
    public void setPurchaseIntent(PurchaseIntent purchaseIntent) { this.purchaseIntent = purchaseIntent; }

    public String getStrengths() { return strengths; }
    public void setStrengths(String strengths) { this.strengths = strengths; }

    public String getWeaknesses() { return weaknesses; }
    public void setWeaknesses(String weaknesses) { this.weaknesses = weaknesses; }

    public String getSuggestions() { return suggestions; }
    public void setSuggestions(String suggestions) { this.suggestions = suggestions; }

    public String getGeneralComment() { return generalComment; }
    public void setGeneralComment(String generalComment) { this.generalComment = generalComment; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }

    public Instant getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Instant updatedAt) { this.updatedAt = updatedAt; }
}
