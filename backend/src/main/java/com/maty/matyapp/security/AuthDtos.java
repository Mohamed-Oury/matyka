package com.maty.matyapp.security;

import com.maty.matyapp.user.UserDtos;
import com.maty.matyapp.user.UserRole;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public final class AuthDtos {
    private AuthDtos() {}

    public record LoginRequest(
            @NotBlank String phone,
            @NotBlank String password
    ) {}

    public record RegisterRequest(
            @NotBlank String fullName,
            @NotBlank String phone,
            String email,
            @NotBlank @Size(min = 4, message = "Le mot de passe doit contenir au moins 4 caractères") String password,
            UserRole role
    ) {}

    public record SyncAccountRequest(
            @NotBlank String fullName,
            @NotBlank String phone,
            @NotBlank @Size(min = 4) String password,
            UserRole role
    ) {}

    public record AuthResponse(
            String token,
            UserDtos.UserResponse user,
            boolean created
    ) {
        public AuthResponse(String token, UserDtos.UserResponse user) {
            this(token, user, false);
        }
    }
}
