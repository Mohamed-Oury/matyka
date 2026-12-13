package com.maty.matyapp.security;

import com.maty.matyapp.common.BusinessException;
import com.maty.matyapp.user.User;
import com.maty.matyapp.user.UserDtos;
import com.maty.matyapp.user.UserRepository;
import com.maty.matyapp.user.UserRole;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final CurrentUserService currentUserService;

    public AuthController(
            UserRepository userRepository,
            PasswordEncoder passwordEncoder,
            JwtService jwtService,
            CurrentUserService currentUserService) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.currentUserService = currentUserService;
    }

    @PostMapping("/login")
    public AuthDtos.AuthResponse login(@Valid @RequestBody AuthDtos.LoginRequest req) {
        String phone = UserDtos.normalizePhone(req.phone());
        User user = userRepository.findByPhone(phone)
                .filter(User::isActive)
                .orElseThrow(() -> new BadCredentialsException("Identifiants invalides"));
        if (!passwordEncoder.matches(req.password(), user.getPasswordHash())) {
            throw new BadCredentialsException("Identifiants invalides");
        }
        return new AuthDtos.AuthResponse(jwtService.generateToken(user), UserDtos.UserResponse.from(user), false);
    }

    @PostMapping("/register")
    @ResponseStatus(HttpStatus.CREATED)
    public AuthDtos.AuthResponse register(@Valid @RequestBody AuthDtos.RegisterRequest req) {
        String phone = UserDtos.normalizePhone(req.phone());
        if (userRepository.existsByPhone(phone)) {
            throw new BusinessException("Ce numéro de téléphone est déjà utilisé");
        }
        User user = new User();
        user.setFullName(req.fullName().trim());
        user.setPhone(phone);
        user.setEmail(req.email() != null && !req.email().isBlank() ? req.email().trim().toLowerCase() : null);
        user.setPasswordHash(passwordEncoder.encode(req.password()));
        user.setRole(req.role() != null ? req.role() : UserRole.CREATOR);
        User saved = userRepository.save(user);
        return new AuthDtos.AuthResponse(jwtService.generateToken(saved), UserDtos.UserResponse.from(saved), true);
    }

    /**
     * Called when the user taps "Synchroniser" from local-first mode:
     * creates the account on the server if it does not exist yet, or logs in if it already exists.
     */
    @PostMapping("/sync-account")
    public AuthDtos.AuthResponse syncAccount(@Valid @RequestBody AuthDtos.SyncAccountRequest req) {
        String phone = UserDtos.normalizePhone(req.phone());
        var existingOpt = userRepository.findByPhone(phone);
        if (existingOpt.isPresent()) {
            User existing = existingOpt.get();
            if (!passwordEncoder.matches(req.password(), existing.getPasswordHash())) {
                throw new BadCredentialsException("Mot de passe incorrect pour le numéro " + phone);
            }
            return new AuthDtos.AuthResponse(jwtService.generateToken(existing), UserDtos.UserResponse.from(existing), false);
        }

        User user = new User();
        user.setFullName(req.fullName().trim());
        user.setPhone(phone);
        user.setPasswordHash(passwordEncoder.encode(req.password()));
        user.setRole(req.role() != null ? req.role() : UserRole.CREATOR);
        User saved = userRepository.save(user);
        return new AuthDtos.AuthResponse(jwtService.generateToken(saved), UserDtos.UserResponse.from(saved), true);
    }

    @GetMapping("/me")
    public UserDtos.UserResponse me() {
        return UserDtos.UserResponse.from(currentUserService.requireCurrentUser());
    }
}
