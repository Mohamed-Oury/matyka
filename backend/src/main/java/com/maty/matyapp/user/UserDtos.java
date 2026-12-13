package com.maty.matyapp.user;

import jakarta.validation.constraints.NotBlank;

import java.time.Instant;
import java.util.UUID;

public final class UserDtos {
    private UserDtos() {}

    public static String normalizePhone(String raw) {
        if (raw == null) return "";
        return raw.replaceAll("[\\s\\-\\.()]", "").trim();
    }

    public record UserResponse(
            UUID id,
            String fullName,
            String email,
            String phone,
            UserRole role,
            boolean active,
            Instant createdAt
    ) {
        public static UserResponse from(User user) {
            return new UserResponse(
                    user.getId(),
                    user.getFullName(),
                    user.getEmail(),
                    user.getPhone(),
                    user.getRole(),
                    user.isActive(),
                    user.getCreatedAt()
            );
        }
    }

    public record CreateTesterRequest(
            @NotBlank String fullName,
            @NotBlank String phone,
            String email,
            String password
    ) {}
}
