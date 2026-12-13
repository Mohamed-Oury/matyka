package com.maty.matyapp.prototype;

import com.maty.matyapp.assignment.AssignmentStatus;
import com.maty.matyapp.assignment.DeliveryChannel;
import com.maty.matyapp.assignment.PrototypeAssignment;
import com.maty.matyapp.assignment.PrototypeAssignmentRepository;
import com.maty.matyapp.common.BusinessException;
import com.maty.matyapp.common.ResourceNotFoundException;
import com.maty.matyapp.product.Product;
import com.maty.matyapp.product.ProductDtos;
import com.maty.matyapp.product.ProductService;
import com.maty.matyapp.product.ProductStatus;
import com.maty.matyapp.security.CurrentUserService;
import com.maty.matyapp.user.User;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.Instant;
import java.util.*;

@Service
public class PrototypeService {

    private static final String CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    private static final SecureRandom RANDOM = new SecureRandom();

    private final PrototypeRepository prototypeRepository;
    private final PrototypeProductRepository prototypeProductRepository;
    private final PrototypeAssignmentRepository assignmentRepository;
    private final ProductService productService;
    private final CurrentUserService currentUserService;

    public PrototypeService(
            PrototypeRepository prototypeRepository,
            PrototypeProductRepository prototypeProductRepository,
            PrototypeAssignmentRepository assignmentRepository,
            ProductService productService,
            CurrentUserService currentUserService) {
        this.prototypeRepository = prototypeRepository;
        this.prototypeProductRepository = prototypeProductRepository;
        this.assignmentRepository = assignmentRepository;
        this.productService = productService;
        this.currentUserService = currentUserService;
    }

    @Transactional(readOnly = true)
    public List<PrototypeDtos.PrototypeResponse> list(PrototypeStatus status) {
        List<Prototype> list = (status != null)
                ? prototypeRepository.findByStatusOrderByUpdatedAtDesc(status)
                : prototypeRepository.findAllByOrderByUpdatedAtDesc();
        return list.stream()
                .map(p -> PrototypeDtos.PrototypeResponse.from(
                        p, assignmentRepository.findByPrototypeIdOrderByCreatedAtAsc(p.getId()).size()))
                .toList();
    }

    @Transactional(readOnly = true)
    public Prototype getEntity(UUID id) {
        return prototypeRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Prototype introuvable : " + id));
    }

    @Transactional(readOnly = true)
    public PrototypeDtos.PrototypeResponse get(UUID id) {
        Prototype p = getEntity(id);
        int count = assignmentRepository.findByPrototypeIdOrderByCreatedAtAsc(p.getId()).size();
        return PrototypeDtos.PrototypeResponse.from(p, count);
    }

    @Transactional
    public PrototypeDtos.PrototypeResponse create(PrototypeDtos.PrototypeRequest req) {
        User currentUser = currentUserService.requireCurrentUser();
        String code = (req.code() != null && !req.code().isBlank())
                ? req.code().trim().toUpperCase(Locale.ROOT)
                : generateCode(req.name(), 1);
        if (prototypeRepository.existsByCodeIgnoreCase(code)) {
            throw new BusinessException("Un prototype avec le code " + code + " existe déjà");
        }

        Prototype proto = new Prototype();
        proto.setCode(code);
        proto.setName(req.name().trim());
        proto.setVersion(1);
        proto.setObjective(req.objective());
        proto.setDescription(req.description());
        proto.setBlindTest(Boolean.TRUE.equals(req.blindTest()));
        proto.setTargetEndDate(req.targetEndDate());
        proto.setStatus(PrototypeStatus.READY);
        proto.setCreatedBy(currentUser);

        attachProducts(proto, req.products());
        Prototype saved = prototypeRepository.save(proto);
        return PrototypeDtos.PrototypeResponse.from(saved, 0);
    }

    @Transactional
    public PrototypeDtos.PrototypeResponse update(UUID id, PrototypeDtos.PrototypeRequest req) {
        Prototype proto = getEntity(id);
        proto.setName(req.name().trim());
        proto.setObjective(req.objective());
        proto.setDescription(req.description());
        if (req.blindTest() != null) {
            proto.setBlindTest(req.blindTest());
        }
        proto.setTargetEndDate(req.targetEndDate());

        proto.getProducts().clear();
        prototypeRepository.flush();
        attachProducts(proto, req.products());

        Prototype saved = prototypeRepository.save(proto);
        int count = assignmentRepository.findByPrototypeIdOrderByCreatedAtAsc(saved.getId()).size();
        return PrototypeDtos.PrototypeResponse.from(saved, count);
    }

    @Transactional
    public PrototypeDtos.PrototypeResponse updateStatus(UUID id, PrototypeStatus status) {
        Prototype proto = getEntity(id);
        proto.setStatus(status);
        Prototype saved = prototypeRepository.save(proto);
        int count = assignmentRepository.findByPrototypeIdOrderByCreatedAtAsc(saved.getId()).size();
        return PrototypeDtos.PrototypeResponse.from(saved, count);
    }

    @Transactional
    public PrototypeDtos.PrototypeResponse createNewVersion(UUID parentId, PrototypeDtos.CreatePrototypeVersionRequest req) {
        User currentUser = currentUserService.requireCurrentUser();
        Prototype parent = getEntity(parentId);
        int nextVersion = parent.getVersion() + 1;

        Prototype vNext = new Prototype();
        String baseName = (req != null && req.name() != null && !req.name().isBlank())
                ? req.name().trim()
                : parent.getName();
        vNext.setCode(generateVersionCode(parent.getCode(), nextVersion));
        vNext.setName(baseName);
        vNext.setVersion(nextVersion);
        vNext.setParentPrototypeId(parent.getId());
        vNext.setIterationNotes(req != null ? req.iterationNotes() : null);
        vNext.setObjective(req != null && req.objective() != null ? req.objective() : parent.getObjective());
        vNext.setDescription(req != null && req.description() != null ? req.description() : parent.getDescription());
        vNext.setBlindTest(req != null && req.blindTest() != null ? req.blindTest() : parent.isBlindTest());
        vNext.setTargetEndDate(req != null && req.targetEndDate() != null ? req.targetEndDate() : parent.getTargetEndDate());
        vNext.setCreatedBy(currentUser);

        List<PrototypeDtos.PrototypeProductInput> productInputs;
        if (req != null && req.products() != null && !req.products().isEmpty()) {
            productInputs = req.products();
        } else {
            productInputs = parent.getProducts().stream()
                    .filter(pp -> pp.getDecision() != PrototypeProductDecision.REJECTED)
                    .map(pp -> new PrototypeDtos.PrototypeProductInput(
                            pp.getProduct().getId(),
                            pp.getSampleLabel(),
                            pp.getDisplayOrder(),
                            pp.getNotes()))
                    .toList();
            if (productInputs.isEmpty()) {
                throw new BusinessException("Veuillez sélectionner au moins un produit pour la v" + nextVersion);
            }
        }
        attachProducts(vNext, productInputs);

        boolean copyTesters = req != null && Boolean.TRUE.equals(req.copyPreviousTesters());
        vNext.setStatus(copyTesters ? PrototypeStatus.IN_TESTING : PrototypeStatus.READY);
        Prototype saved = prototypeRepository.save(vNext);

        int assignmentCount = 0;
        if (copyTesters) {
            List<PrototypeAssignment> prevAssignments = assignmentRepository.findByPrototypeIdOrderByCreatedAtAsc(parent.getId());
            for (PrototypeAssignment prev : prevAssignments) {
                PrototypeAssignment nextA = new PrototypeAssignment();
                nextA.setPrototype(saved);
                nextA.setTester(prev.getTester());
                nextA.setAccessCode(generateAccessCode());
                nextA.setDeliveryChannel(prev.getDeliveryChannel() != null ? prev.getDeliveryChannel() : DeliveryChannel.BOTH);
                nextA.setStatus(AssignmentStatus.SENT);
                nextA.setSentAt(Instant.now());
                nextA.setDueDate(saved.getTargetEndDate());
                nextA.setNotes("Nouvelle version v" + nextVersion + " suite aux retours précédents");
                assignmentRepository.save(nextA);
                assignmentCount++;
            }
        }

        return PrototypeDtos.PrototypeResponse.from(saved, assignmentCount);
    }

    @Transactional
    public PrototypeDtos.PrototypeProductResponse recordDecision(
            UUID prototypeId,
            UUID prototypeProductId,
            PrototypeDtos.PrototypeProductDecisionRequest req) {
        PrototypeProduct pp = prototypeProductRepository.findByIdAndPrototypeId(prototypeProductId, prototypeId)
                .orElseThrow(() -> new ResourceNotFoundException("Produit introuvable dans ce prototype"));

        pp.setDecision(req.decision());
        if (req.notes() != null) {
            pp.setNotes(req.notes());
        }

        if (req.decision() == PrototypeProductDecision.VALIDATED) {
            productService.validateProduct(
                    pp.getProduct().getId(),
                    new ProductDtos.ValidateProductRequest(prototypeId, req.notes()));
        } else if (req.decision() == PrototypeProductDecision.REJECTED) {
            productService.rejectProduct(pp.getProduct().getId(), req.notes());
        }

        PrototypeProduct saved = prototypeProductRepository.save(pp);
        return PrototypeDtos.PrototypeProductResponse.from(saved);
    }

    private void attachProducts(Prototype proto, List<PrototypeDtos.PrototypeProductInput> inputs) {
        Set<UUID> seen = new HashSet<>();
        int index = 0;
        for (PrototypeDtos.PrototypeProductInput input : inputs) {
            if (!seen.add(input.productId())) {
                throw new BusinessException("Un produit est déjà présent dans ce prototype");
            }
            Product product = productService.getEntity(input.productId());
            if (product.getStatus() == ProductStatus.DRAFT) {
                product.setStatus(ProductStatus.IN_TESTING);
            }
            PrototypeProduct pp = new PrototypeProduct();
            pp.setPrototype(proto);
            pp.setProduct(product);
            String defaultLabel = "Échantillon " + (char) ('A' + (index % 26));
            pp.setSampleLabel(input.sampleLabel() != null && !input.sampleLabel().isBlank()
                    ? input.sampleLabel().trim()
                    : defaultLabel);
            pp.setDisplayOrder(input.displayOrder() != null ? input.displayOrder() : (index + 1));
            pp.setNotes(input.notes());
            proto.getProducts().add(pp);
            index++;
        }
    }

    private String generateCode(String name, int version) {
        String clean = name.replaceAll("[^A-Za-z0-9]", "").toUpperCase(Locale.ROOT);
        String prefix = clean.substring(0, Math.min(4, clean.length()));
        if (prefix.isEmpty()) prefix = "PRT";
        String suffix = UUID.randomUUID().toString().substring(0, 4).toUpperCase(Locale.ROOT);
        return "PRT-" + prefix + "-" + suffix + "-V" + version;
    }

    private String generateVersionCode(String parentCode, int nextVersion) {
        String base = parentCode.replaceAll("-V\\d+$", "");
        String candidate = base + "-V" + nextVersion;
        if (!prototypeRepository.existsByCodeIgnoreCase(candidate)) {
            return candidate;
        }
        return base + "-V" + nextVersion + "-" + UUID.randomUUID().toString().substring(0, 3).toUpperCase(Locale.ROOT);
    }

    private String generateAccessCode() {
        for (int attempt = 0; attempt < 20; attempt++) {
            StringBuilder sb = new StringBuilder("MTY-");
            for (int i = 0; i < 6; i++) {
                sb.append(CODE_CHARS.charAt(RANDOM.nextInt(CODE_CHARS.length())));
            }
            String code = sb.toString();
            if (!assignmentRepository.existsByAccessCodeIgnoreCase(code)) {
                return code;
            }
        }
        return "MTY-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase(Locale.ROOT);
    }
}
