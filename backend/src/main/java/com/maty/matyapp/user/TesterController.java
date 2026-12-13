package com.maty.matyapp.user;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/v1/testers")
public class TesterController {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;

    public TesterController(UserRepository userRepository, PasswordEncoder passwordEncoder) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR', 'SUPERVISOR')")
    public List<UserDtos.UserResponse> listTesters() {
        return userRepository.findByRoleAndActiveTrueOrderByFullNameAsc(UserRole.TESTER)
                .stream()
                .map(UserDtos.UserResponse::from)
                .toList();
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAnyRole('ADMIN', 'CREATOR')")
    public UserDtos.UserResponse createTester(@Valid @RequestBody UserDtos.CreateTesterRequest req) {
        String phone = UserDtos.normalizePhone(req.phone());
        // Idempotent by phone during offline->online sync
        var existing = userRepository.findByPhone(phone);
        if (existing.isPresent()) {
            return UserDtos.UserResponse.from(existing.get());
        }
        User tester = new User();
        tester.setFullName(req.fullName().trim());
        tester.setPhone(phone);
        tester.setEmail(req.email() != null && !req.email().isBlank() ? req.email().trim().toLowerCase() : null);
        tester.setRole(UserRole.TESTER);
        String rawPassword = (req.password() == null || req.password().isBlank()) ? "123456" : req.password();
        tester.setPasswordHash(passwordEncoder.encode(rawPassword));
        return UserDtos.UserResponse.from(userRepository.save(tester));
    }
}
