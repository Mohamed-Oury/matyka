package com.maty.matyapp.prototype;

import com.maty.matyapp.product.Product;
import jakarta.persistence.*;

import java.util.UUID;

@Entity
@Table(name = "prototype_products")
public class PrototypeProduct {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "prototype_id", nullable = false)
    private Prototype prototype;

    @ManyToOne(fetch = FetchType.EAGER, optional = false)
    @JoinColumn(name = "product_id", nullable = false)
    private Product product;

    @Column(name = "sample_label", nullable = false, length = 80)
    private String sampleLabel;

    @Column(name = "display_order", nullable = false)
    private int displayOrder = 1;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 30)
    private PrototypeProductDecision decision = PrototypeProductDecision.PENDING;

    @Column(columnDefinition = "TEXT")
    private String notes;

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public Prototype getPrototype() { return prototype; }
    public void setPrototype(Prototype prototype) { this.prototype = prototype; }

    public Product getProduct() { return product; }
    public void setProduct(Product product) { this.product = product; }

    public String getSampleLabel() { return sampleLabel; }
    public void setSampleLabel(String sampleLabel) { this.sampleLabel = sampleLabel; }

    public int getDisplayOrder() { return displayOrder; }
    public void setDisplayOrder(int displayOrder) { this.displayOrder = displayOrder; }

    public PrototypeProductDecision getDecision() { return decision; }
    public void setDecision(PrototypeProductDecision decision) { this.decision = decision; }

    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }
}
