-- MatyApp PostgreSQL Initial Schema
-- Supports: Ingredients, Products (with v1 -> v2 lineage & Produits OK),
-- Prototypes (with v1 -> v2 iterations & blind testing),
-- Tester Assignments (account + access code), and Sensory Reviews.

CREATE TABLE users (
    id UUID PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    email VARCHAR(180) NOT NULL UNIQUE,
    phone VARCHAR(40),
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(30) NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE TABLE ingredients (
    id UUID PRIMARY KEY,
    code VARCHAR(60) NOT NULL UNIQUE,
    name VARCHAR(160) NOT NULL,
    category VARCHAR(40) NOT NULL,
    origin VARCHAR(120),
    supplier VARCHAR(160),
    default_unit VARCHAR(20) NOT NULL DEFAULT 'G',
    unit_cost NUMERIC(12, 4) NOT NULL DEFAULT 0,
    aromatic_notes TEXT,
    allergens TEXT,
    stock_quantity NUMERIC(12, 3) NOT NULL DEFAULT 0,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE TABLE products (
    id UUID PRIMARY KEY,
    code VARCHAR(60) NOT NULL UNIQUE,
    name VARCHAR(180) NOT NULL,
    version INTEGER NOT NULL DEFAULT 1,
    root_product_id UUID REFERENCES products(id),
    parent_product_id UUID REFERENCES products(id),
    iteration_notes TEXT,
    category VARCHAR(80),
    description TEXT,
    preparation_notes TEXT,
    target_weight_grams NUMERIC(10, 2) NOT NULL DEFAULT 100.00,
    status VARCHAR(30) NOT NULL DEFAULT 'DRAFT',
    validated_at TIMESTAMP WITH TIME ZONE,
    validated_by UUID REFERENCES users(id),
    validated_from_prototype_id UUID,
    validation_notes TEXT,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_products_status ON products(status);
CREATE INDEX idx_products_root ON products(root_product_id);

CREATE TABLE product_ingredients (
    id UUID PRIMARY KEY,
    product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    ingredient_id UUID NOT NULL REFERENCES ingredients(id),
    quantity NUMERIC(10, 3) NOT NULL,
    unit VARCHAR(20) NOT NULL DEFAULT 'G',
    percentage NUMERIC(6, 2) NOT NULL DEFAULT 0,
    notes TEXT,
    CONSTRAINT uk_product_ingredient UNIQUE (product_id, ingredient_id)
);

CREATE TABLE prototypes (
    id UUID PRIMARY KEY,
    code VARCHAR(60) NOT NULL UNIQUE,
    name VARCHAR(180) NOT NULL,
    version INTEGER NOT NULL DEFAULT 1,
    parent_prototype_id UUID REFERENCES prototypes(id),
    iteration_notes TEXT,
    objective TEXT,
    description TEXT,
    blind_test BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(30) NOT NULL DEFAULT 'DRAFT',
    target_end_date DATE,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

ALTER TABLE products
    ADD CONSTRAINT fk_products_validated_from_prototype
    FOREIGN KEY (validated_from_prototype_id) REFERENCES prototypes(id);

CREATE TABLE prototype_products (
    id UUID PRIMARY KEY,
    prototype_id UUID NOT NULL REFERENCES prototypes(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(id),
    sample_label VARCHAR(80) NOT NULL,
    display_order INTEGER NOT NULL DEFAULT 1,
    decision VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    notes TEXT,
    CONSTRAINT uk_prototype_product UNIQUE (prototype_id, product_id)
);

CREATE TABLE prototype_assignments (
    id UUID PRIMARY KEY,
    prototype_id UUID NOT NULL REFERENCES prototypes(id) ON DELETE CASCADE,
    tester_id UUID NOT NULL REFERENCES users(id),
    access_code VARCHAR(32) NOT NULL UNIQUE,
    delivery_channel VARCHAR(30) NOT NULL DEFAULT 'BOTH',
    status VARCHAR(30) NOT NULL DEFAULT 'ASSIGNED',
    sent_at TIMESTAMP WITH TIME ZONE,
    due_date DATE,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    CONSTRAINT uk_prototype_tester UNIQUE (prototype_id, tester_id)
);

CREATE INDEX idx_assignments_tester ON prototype_assignments(tester_id);
CREATE INDEX idx_assignments_code ON prototype_assignments(access_code);

CREATE TABLE product_reviews (
    id UUID PRIMARY KEY,
    assignment_id UUID NOT NULL REFERENCES prototype_assignments(id) ON DELETE CASCADE,
    prototype_product_id UUID NOT NULL REFERENCES prototype_products(id) ON DELETE CASCADE,
    tester_id UUID NOT NULL REFERENCES users(id),
    overall_rating SMALLINT NOT NULL CHECK (overall_rating BETWEEN 1 AND 5),
    aroma_rating SMALLINT NOT NULL CHECK (aroma_rating BETWEEN 1 AND 5),
    taste_rating SMALLINT NOT NULL CHECK (taste_rating BETWEEN 1 AND 5),
    spice_level_rating SMALLINT NOT NULL CHECK (spice_level_rating BETWEEN 1 AND 5),
    visual_rating SMALLINT NOT NULL CHECK (visual_rating BETWEEN 1 AND 5),
    texture_rating SMALLINT NOT NULL CHECK (texture_rating BETWEEN 1 AND 5),
    purchase_intent VARCHAR(20) NOT NULL,
    strengths TEXT,
    weaknesses TEXT,
    suggestions TEXT,
    general_comment TEXT,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    CONSTRAINT uk_review_assignment_product UNIQUE (assignment_id, prototype_product_id)
);

CREATE INDEX idx_reviews_prototype_product ON product_reviews(prototype_product_id);
