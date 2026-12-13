package com.maty.matyapp.assignment;

import com.maty.matyapp.prototype.Prototype;
import com.maty.matyapp.user.User;
import jakarta.persistence.*;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "prototype_assignments")
public class PrototypeAssignment {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "prototype_id", nullable = false)
    private Prototype prototype;

    @ManyToOne(fetch = FetchType.EAGER, optional = false)
    @JoinColumn(name = "tester_id", nullable = false)
    private User tester;

    @Column(name = "access_code", nullable = false, unique = true, length = 32)
    private String accessCode;

    @Enumerated(EnumType.STRING)
    @Column(name = "delivery_channel", nullable = false, length = 30)
    private DeliveryChannel deliveryChannel = DeliveryChannel.BOTH;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 30)
    private AssignmentStatus status = AssignmentStatus.ASSIGNED;

    @Column(name = "sent_at")
    private Instant sentAt;

    @Column(name = "due_date")
    private LocalDate dueDate;

    @Column(columnDefinition = "TEXT")
    private String notes;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt = Instant.now();

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public Prototype getPrototype() { return prototype; }
    public void setPrototype(Prototype prototype) { this.prototype = prototype; }

    public User getTester() { return tester; }
    public void setTester(User tester) { this.tester = tester; }

    public String getAccessCode() { return accessCode; }
    public void setAccessCode(String accessCode) { this.accessCode = accessCode; }

    public DeliveryChannel getDeliveryChannel() { return deliveryChannel; }
    public void setDeliveryChannel(DeliveryChannel deliveryChannel) { this.deliveryChannel = deliveryChannel; }

    public AssignmentStatus getStatus() { return status; }
    public void setStatus(AssignmentStatus status) { this.status = status; }

    public Instant getSentAt() { return sentAt; }
    public void setSentAt(Instant sentAt) { this.sentAt = sentAt; }

    public LocalDate getDueDate() { return dueDate; }
    public void setDueDate(LocalDate dueDate) { this.dueDate = dueDate; }

    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }
}
