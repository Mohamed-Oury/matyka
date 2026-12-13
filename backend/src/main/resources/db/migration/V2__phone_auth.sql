-- Switch primary login identifier to phone number (email becomes optional)
UPDATE users SET phone = '+225000000' || SUBSTRING(id::text, 1, 6) WHERE phone IS NULL OR TRIM(phone) = '';

ALTER TABLE users ALTER COLUMN email DROP NOT NULL;
ALTER TABLE users ALTER COLUMN phone SET NOT NULL;
ALTER TABLE users ADD CONSTRAINT uk_users_phone UNIQUE (phone);
