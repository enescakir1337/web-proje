-- 66 Vizite - MySQL seması, saklı yordamlar ve tetikleyiciler
-- Kurulum: php backend/database/kurulum.php
-- Ayirici satiri bir SQL ifadesinin sonunu belirtir (PDO icin).

-- @@SPLIT@@
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    salt VARCHAR(64) NOT NULL DEFAULT '',
    phone_number VARCHAR(20) DEFAULT NULL,
    occupation VARCHAR(100) DEFAULT NULL,
    role ENUM('root', 'admin', 'user') NOT NULL DEFAULT 'user',
    plan_tier ENUM('free', 'pro', 'business') NOT NULL DEFAULT 'free',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- @@SPLIT@@
ALTER TABLE users MODIFY role ENUM('root', 'admin', 'user') NOT NULL DEFAULT 'user';

-- @@SPLIT@@
CREATE TABLE IF NOT EXISTS vehicles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    plate_number VARCHAR(20) NOT NULL,
    brand_model VARCHAR(100) DEFAULT NULL,
    color VARCHAR(50) DEFAULT NULL,
    owner_name VARCHAR(150) DEFAULT NULL,
    contact_phone VARCHAR(30) DEFAULT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_vehicles_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- @@SPLIT@@
CREATE TABLE IF NOT EXISTS purchases (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    package_name VARCHAR(50) NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    status ENUM('pending', 'completed', 'cancelled') NOT NULL DEFAULT 'completed',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_purchases_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- @@SPLIT@@
CREATE TABLE IF NOT EXISTS qr_codes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    vehicle_id INT NOT NULL,
    qr_token VARCHAR(64) NOT NULL UNIQUE,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    scan_count INT NOT NULL DEFAULT 0,
    purchase_id INT DEFAULT NULL,
    call_number VARCHAR(30) DEFAULT NULL,
    auto_message TEXT DEFAULT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_qr_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE CASCADE,
    CONSTRAINT fk_qr_purchase FOREIGN KEY (purchase_id) REFERENCES purchases(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- @@SPLIT@@
CREATE TABLE IF NOT EXISTS login_attempts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    attempt_key VARCHAR(128) NOT NULL,
    attempted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- @@SPLIT@@
CREATE TABLE IF NOT EXISTS password_resets (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    token_hash VARCHAR(64) NOT NULL UNIQUE,
    expires_at DATETIME NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_resets_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- @@SPLIT@@
CREATE TABLE IF NOT EXISTS activity_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT DEFAULT NULL,
    user_name VARCHAR(100) DEFAULT NULL,
    user_email VARCHAR(150) DEFAULT NULL,
    action_type VARCHAR(40) NOT NULL,
    description VARCHAR(255) NOT NULL,
    ip_address VARCHAR(45) DEFAULT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_logs_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- @@SPLIT@@
CREATE TABLE IF NOT EXISTS site_settings (
    setting_key VARCHAR(64) PRIMARY KEY,
    setting_value VARCHAR(255) NOT NULL,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- @@SPLIT@@
CREATE INDEX idx_users_email ON users(email);

-- @@SPLIT@@
CREATE INDEX idx_vehicles_user ON vehicles(user_id);

-- @@SPLIT@@
CREATE INDEX idx_qr_token ON qr_codes(qr_token);

-- @@SPLIT@@
CREATE INDEX idx_purchases_user ON purchases(user_id);

-- @@SPLIT@@
CREATE INDEX idx_login_attempts ON login_attempts(attempt_key, attempted_at);

-- @@SPLIT@@
CREATE INDEX idx_resets_user ON password_resets(user_id);

-- @@SPLIT@@
CREATE INDEX idx_activity_logs_user ON activity_logs(user_id);

-- @@SPLIT@@
CREATE INDEX idx_activity_logs_action ON activity_logs(action_type);

-- @@SPLIT@@
CREATE INDEX idx_activity_logs_created ON activity_logs(created_at);

-- ============================================================
-- TETİKLEYİCİLER: updated_at alanlarını otomatik günceller
-- ============================================================

-- @@SPLIT@@
DROP TRIGGER IF EXISTS trg_users_before_update;

-- @@SPLIT@@
CREATE TRIGGER trg_users_before_update BEFORE UPDATE ON users
FOR EACH ROW SET NEW.updated_at = UTC_TIMESTAMP();

-- @@SPLIT@@
DROP TRIGGER IF EXISTS trg_vehicles_before_update;

-- @@SPLIT@@
CREATE TRIGGER trg_vehicles_before_update BEFORE UPDATE ON vehicles
FOR EACH ROW SET NEW.updated_at = UTC_TIMESTAMP();

-- @@SPLIT@@
DROP TRIGGER IF EXISTS trg_qr_codes_before_update;

-- @@SPLIT@@
CREATE TRIGGER trg_qr_codes_before_update BEFORE UPDATE ON qr_codes
FOR EACH ROW SET NEW.updated_at = UTC_TIMESTAMP();

-- @@SPLIT@@
DROP TRIGGER IF EXISTS trg_site_settings_before_update;

-- @@SPLIT@@
CREATE TRIGGER trg_site_settings_before_update BEFORE UPDATE ON site_settings
FOR EACH ROW SET NEW.updated_at = UTC_TIMESTAMP();

-- ============================================================
-- SAKLI YORDAMLAR: Uygulama kodu yalnızca bunları çağırır
-- ============================================================

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_user_register;

-- @@SPLIT@@
CREATE PROCEDURE sp_user_register(
    IN p_full_name VARCHAR(100),
    IN p_email VARCHAR(150),
    IN p_password_hash VARCHAR(255),
    IN p_salt VARCHAR(64),
    IN p_phone VARCHAR(20),
    IN p_occupation VARCHAR(100),
    IN p_role VARCHAR(20),
    IN p_plan VARCHAR(20)
)
MODIFIES SQL DATA
BEGIN
    DECLARE v_exists INT DEFAULT 0;
    SELECT COUNT(*) INTO v_exists FROM users WHERE email = p_email;
    IF v_exists > 0 THEN
        SELECT 'DUPLICATE' AS status, 0 AS user_id;
    ELSE
        INSERT INTO users (full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier)
        VALUES (p_full_name, p_email, p_password_hash, p_salt, p_phone, p_occupation, p_role, p_plan);
        SELECT 'OK' AS status, LAST_INSERT_ID() AS user_id;
    END IF;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_user_authenticate;

-- @@SPLIT@@
CREATE PROCEDURE sp_user_authenticate(IN p_email VARCHAR(150))
READS SQL DATA
BEGIN
    SELECT id, full_name, email, password_hash, salt, plan_tier, role, created_at
    FROM users WHERE email = p_email LIMIT 1;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_user_get_all;

-- @@SPLIT@@
CREATE PROCEDURE sp_user_get_all()
READS SQL DATA
BEGIN
    SELECT id, full_name, email, role, plan_tier, created_at FROM users ORDER BY id DESC;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_user_get_by_id;

-- @@SPLIT@@
CREATE PROCEDURE sp_user_get_by_id(IN p_id INT)
READS SQL DATA
BEGIN
    SELECT id, full_name, email, plan_tier, role, phone_number, occupation, created_at
    FROM users WHERE id = p_id LIMIT 1;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_user_id_by_email;

-- @@SPLIT@@
CREATE PROCEDURE sp_user_id_by_email(IN p_email VARCHAR(150))
READS SQL DATA
BEGIN
    SELECT id FROM users WHERE email = p_email LIMIT 1;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_user_get_password;

-- @@SPLIT@@
CREATE PROCEDURE sp_user_get_password(IN p_id INT)
READS SQL DATA
BEGIN
    SELECT password_hash, salt FROM users WHERE id = p_id LIMIT 1;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_user_set_plan;

-- @@SPLIT@@
CREATE PROCEDURE sp_user_set_plan(IN p_id INT, IN p_plan VARCHAR(20))
MODIFIES SQL DATA
BEGIN
    UPDATE users SET plan_tier = p_plan WHERE id = p_id;
    SELECT ROW_COUNT() AS affected;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_user_update_profile;

-- @@SPLIT@@
CREATE PROCEDURE sp_user_update_profile(
    IN p_id INT,
    IN p_full_name VARCHAR(100),
    IN p_phone VARCHAR(20),
    IN p_occupation VARCHAR(100)
)
MODIFIES SQL DATA
BEGIN
    UPDATE users
    SET full_name = p_full_name, phone_number = p_phone, occupation = p_occupation
    WHERE id = p_id;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_user_update_password;

-- @@SPLIT@@
CREATE PROCEDURE sp_user_update_password(IN p_id INT, IN p_hash VARCHAR(255))
MODIFIES SQL DATA
BEGIN
    UPDATE users SET password_hash = p_hash WHERE id = p_id;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_admin_user_update;

-- @@SPLIT@@
CREATE PROCEDURE sp_admin_user_update(IN p_id INT, IN p_role VARCHAR(20), IN p_plan VARCHAR(20))
MODIFIES SQL DATA
BEGIN
    UPDATE users SET role = p_role, plan_tier = p_plan WHERE id = p_id;
    SELECT ROW_COUNT() AS affected;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_admin_user_delete;

-- @@SPLIT@@
CREATE PROCEDURE sp_admin_user_delete(IN p_id INT)
MODIFIES SQL DATA
BEGIN
    DELETE FROM users WHERE id = p_id;
    SELECT ROW_COUNT() AS affected;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_admin_stats;

-- @@SPLIT@@
CREATE PROCEDURE sp_admin_stats()
READS SQL DATA
BEGIN
    SELECT
        (SELECT COUNT(*) FROM users) AS user_count,
        (SELECT COUNT(*) FROM vehicles) AS vehicle_count,
        (SELECT COUNT(*) FROM qr_codes WHERE is_active = 1) AS active_qr_count,
        (SELECT COALESCE(SUM(scan_count), 0) FROM qr_codes) AS total_scans;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_vehicle_create;

-- @@SPLIT@@
CREATE PROCEDURE sp_vehicle_create(
    IN p_user_id INT,
    IN p_plate VARCHAR(20),
    IN p_brand VARCHAR(100),
    IN p_color VARCHAR(50),
    IN p_owner VARCHAR(150),
    IN p_phone VARCHAR(30)
)
MODIFIES SQL DATA
BEGIN
    INSERT INTO vehicles (user_id, plate_number, brand_model, color, owner_name, contact_phone)
    VALUES (p_user_id, p_plate, p_brand, p_color, p_owner, p_phone);
    SELECT LAST_INSERT_ID() AS id;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_vehicle_list;

-- @@SPLIT@@
CREATE PROCEDURE sp_vehicle_list(IN p_user_id INT)
READS SQL DATA
BEGIN
    SELECT * FROM vehicles WHERE user_id = p_user_id ORDER BY id DESC;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_vehicle_find_by_plate;

-- @@SPLIT@@
CREATE PROCEDURE sp_vehicle_find_by_plate(IN p_user_id INT, IN p_plate VARCHAR(20), IN p_exclude INT)
READS SQL DATA
BEGIN
    SELECT * FROM vehicles
    WHERE user_id = p_user_id AND plate_number = p_plate AND id <> p_exclude
    LIMIT 1;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_vehicle_get_for_owner;

-- @@SPLIT@@
CREATE PROCEDURE sp_vehicle_get_for_owner(IN p_id INT, IN p_user_id INT)
READS SQL DATA
BEGIN
    SELECT * FROM vehicles WHERE id = p_id AND user_id = p_user_id LIMIT 1;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_vehicle_update;

-- @@SPLIT@@
CREATE PROCEDURE sp_vehicle_update(
    IN p_id INT,
    IN p_user_id INT,
    IN p_plate VARCHAR(20),
    IN p_brand VARCHAR(100),
    IN p_color VARCHAR(50),
    IN p_owner VARCHAR(150),
    IN p_phone VARCHAR(30)
)
MODIFIES SQL DATA
BEGIN
    UPDATE vehicles
    SET plate_number = p_plate, brand_model = p_brand, color = p_color,
        owner_name = p_owner, contact_phone = p_phone
    WHERE id = p_id AND user_id = p_user_id;
    SELECT ROW_COUNT() AS affected;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_vehicle_delete;

-- @@SPLIT@@
CREATE PROCEDURE sp_vehicle_delete(IN p_id INT, IN p_user_id INT)
MODIFIES SQL DATA
BEGIN
    DELETE FROM vehicles WHERE id = p_id AND user_id = p_user_id;
    SELECT ROW_COUNT() AS affected;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_purchase_list_by_user;

-- @@SPLIT@@
CREATE PROCEDURE sp_purchase_list_by_user(IN p_user_id INT)
READS SQL DATA
BEGIN
    SELECT * FROM purchases WHERE user_id = p_user_id ORDER BY created_at DESC;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_purchase_create;

-- @@SPLIT@@
CREATE PROCEDURE sp_purchase_create(
    IN p_user_id INT,
    IN p_package VARCHAR(50),
    IN p_quantity INT,
    IN p_amount DECIMAL(10,2)
)
MODIFIES SQL DATA
BEGIN
    INSERT INTO purchases (user_id, package_name, quantity, amount, status)
    VALUES (p_user_id, p_package, p_quantity, p_amount, 'completed');
    SELECT LAST_INSERT_ID() AS id;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_qr_create;

-- @@SPLIT@@
CREATE PROCEDURE sp_qr_create(
    IN p_vehicle_id INT,
    IN p_purchase_id INT,
    IN p_qr_token VARCHAR(64),
    IN p_call_number VARCHAR(30),
    IN p_auto_message TEXT
)
MODIFIES SQL DATA
BEGIN
    DECLARE v_found INT DEFAULT 0;
    DECLARE v_user_id INT DEFAULT 0;
    DECLARE v_plate VARCHAR(20) DEFAULT '';
    DECLARE v_brand VARCHAR(100) DEFAULT '';
    DECLARE v_color VARCHAR(50) DEFAULT '';
    DECLARE v_contact VARCHAR(30) DEFAULT NULL;
    DECLARE v_purchase_id INT DEFAULT NULL;
    DECLARE v_new_id INT DEFAULT 0;

    SELECT COUNT(*) INTO v_found FROM vehicles WHERE id = p_vehicle_id;
    IF v_found = 0 THEN
        SELECT 'NOT_FOUND' AS status, 0 AS id, NULL AS purchase_id,
               '' AS plate_number, '' AS brand_model, '' AS color, NULL AS contact_phone;
    ELSE
        SELECT user_id, plate_number, COALESCE(brand_model, ''), COALESCE(color, ''), contact_phone
        INTO v_user_id, v_plate, v_brand, v_color, v_contact
        FROM vehicles WHERE id = p_vehicle_id LIMIT 1;

        IF p_purchase_id IS NULL THEN
            SELECT id INTO v_purchase_id
            FROM purchases
            WHERE user_id = v_user_id AND status = 'completed'
            ORDER BY id DESC LIMIT 1;
        ELSE
            SET v_purchase_id = p_purchase_id;
        END IF;

        INSERT INTO qr_codes (vehicle_id, qr_token, purchase_id, call_number, auto_message)
        VALUES (p_vehicle_id, p_qr_token, v_purchase_id, p_call_number, p_auto_message);
        SET v_new_id = LAST_INSERT_ID();

        SELECT 'OK' AS status, v_new_id AS id, v_purchase_id AS purchase_id,
               v_plate AS plate_number, v_brand AS brand_model, v_color AS color,
               v_contact AS contact_phone;
    END IF;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_qr_list_by_user;

-- @@SPLIT@@
CREATE PROCEDURE sp_qr_list_by_user(IN p_user_id INT)
READS SQL DATA
BEGIN
    SELECT qc.*, v.plate_number, v.brand_model, v.color, v.user_id,
           p.package_name, p.amount
    FROM qr_codes qc
    INNER JOIN vehicles v ON v.id = qc.vehicle_id
    LEFT JOIN purchases p ON p.id = qc.purchase_id
    WHERE v.user_id = p_user_id
    ORDER BY qc.created_at DESC;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_qr_get_active_by_token;

-- @@SPLIT@@
CREATE PROCEDURE sp_qr_get_active_by_token(IN p_token VARCHAR(64))
READS SQL DATA
BEGIN
    SELECT qc.*, v.plate_number, v.brand_model, v.color, v.owner_name,
           v.contact_phone AS vehicle_contact
    FROM qr_codes qc
    LEFT JOIN vehicles v ON v.id = qc.vehicle_id
    WHERE qc.qr_token = p_token AND qc.is_active = 1
    LIMIT 1;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_qr_get_by_id;

-- @@SPLIT@@
CREATE PROCEDURE sp_qr_get_by_id(IN p_id INT)
READS SQL DATA
BEGIN
    SELECT qc.*, v.plate_number, v.brand_model, v.color, v.user_id,
           p.package_name, p.amount
    FROM qr_codes qc
    LEFT JOIN vehicles v ON v.id = qc.vehicle_id
    LEFT JOIN purchases p ON p.id = qc.purchase_id
    WHERE qc.id = p_id LIMIT 1;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_qr_increment_scan;

-- @@SPLIT@@
CREATE PROCEDURE sp_qr_increment_scan(IN p_id INT)
MODIFIES SQL DATA
BEGIN
    UPDATE qr_codes SET scan_count = scan_count + 1
    WHERE id = p_id AND is_active = 1;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_qr_set_active;

-- @@SPLIT@@
CREATE PROCEDURE sp_qr_set_active(IN p_id INT, IN p_user_id INT, IN p_active TINYINT(1))
MODIFIES SQL DATA
BEGIN
    UPDATE qr_codes
    SET is_active = p_active
    WHERE id = p_id
      AND vehicle_id IN (SELECT id FROM vehicles WHERE user_id = p_user_id);
    SELECT ROW_COUNT() AS affected;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_qr_rotate;

-- @@SPLIT@@
CREATE PROCEDURE sp_qr_rotate(IN p_id INT, IN p_user_id INT, IN p_token VARCHAR(64))
MODIFIES SQL DATA
BEGIN
    DECLARE v_found INT DEFAULT 0;
    SELECT COUNT(*) INTO v_found
    FROM qr_codes qc
    INNER JOIN vehicles v ON v.id = qc.vehicle_id
    WHERE qc.id = p_id AND v.user_id = p_user_id;

    IF v_found = 0 THEN
        SELECT 'NOT_FOUND' AS status;
    ELSE
        UPDATE qr_codes SET qr_token = p_token, is_active = 1 WHERE id = p_id;
        SELECT 'OK' AS status;
    END IF;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_qr_delete;

-- @@SPLIT@@
CREATE PROCEDURE sp_qr_delete(IN p_id INT, IN p_user_id INT)
MODIFIES SQL DATA
BEGIN
    DELETE FROM qr_codes
    WHERE id = p_id
      AND vehicle_id IN (SELECT id FROM vehicles WHERE user_id = p_user_id);
    SELECT ROW_COUNT() AS affected;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_rate_limit_record;

-- @@SPLIT@@
CREATE PROCEDURE sp_rate_limit_record(IN p_key VARCHAR(128))
MODIFIES SQL DATA
BEGIN
    INSERT INTO login_attempts (attempt_key) VALUES (p_key);
    DELETE FROM login_attempts
    WHERE attempted_at < DATE_SUB(UTC_TIMESTAMP(), INTERVAL 1 DAY);
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_rate_limit_count;

-- @@SPLIT@@
CREATE PROCEDURE sp_rate_limit_count(IN p_key VARCHAR(128), IN p_cutoff DATETIME)
READS SQL DATA
BEGIN
    SELECT COUNT(*) AS attempts
    FROM login_attempts
    WHERE attempt_key = p_key AND attempted_at >= p_cutoff;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_password_reset_create;

-- @@SPLIT@@
CREATE PROCEDURE sp_password_reset_create(
    IN p_user_id INT,
    IN p_token_hash VARCHAR(64),
    IN p_expires DATETIME
)
MODIFIES SQL DATA
BEGIN
    DELETE FROM password_resets
    WHERE user_id = p_user_id OR expires_at < UTC_TIMESTAMP();
    INSERT INTO password_resets (user_id, token_hash, expires_at)
    VALUES (p_user_id, p_token_hash, p_expires);
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_password_reset_consume;

-- @@SPLIT@@
CREATE PROCEDURE sp_password_reset_consume(IN p_token_hash VARCHAR(64), IN p_new_hash VARCHAR(255))
MODIFIES SQL DATA
BEGIN
    DECLARE v_id INT DEFAULT 0;
    DECLARE v_user_id INT DEFAULT 0;

    DELETE FROM password_resets WHERE expires_at < UTC_TIMESTAMP();

    SELECT id, user_id INTO v_id, v_user_id
    FROM password_resets
    WHERE token_hash = p_token_hash AND expires_at >= UTC_TIMESTAMP()
    LIMIT 1;

    IF v_id = 0 THEN
        SELECT 'INVALID' AS status, 0 AS user_id;
    ELSE
        CALL sp_user_update_password(v_user_id, p_new_hash);
        DELETE FROM password_resets WHERE id = v_id;
        SELECT 'OK' AS status, v_user_id AS user_id;
    END IF;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_log_create;

-- @@SPLIT@@
CREATE PROCEDURE sp_log_create(
    IN p_user_id INT,
    IN p_action_type VARCHAR(40),
    IN p_description VARCHAR(255),
    IN p_ip_address VARCHAR(45)
)
MODIFIES SQL DATA
BEGIN
    DECLARE v_name VARCHAR(100) DEFAULT NULL;
    DECLARE v_email VARCHAR(150) DEFAULT NULL;

    IF p_user_id IS NOT NULL AND p_user_id > 0 THEN
        SELECT full_name, email INTO v_name, v_email
        FROM users WHERE id = p_user_id LIMIT 1;
    END IF;

    INSERT INTO activity_logs (user_id, user_name, user_email, action_type, description, ip_address)
    VALUES (
        IF(p_user_id IS NOT NULL AND p_user_id > 0, p_user_id, NULL),
        v_name,
        v_email,
        p_action_type,
        p_description,
        p_ip_address
    );
    SELECT LAST_INSERT_ID() AS id;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_log_list;

-- @@SPLIT@@
CREATE PROCEDURE sp_log_list(
    IN p_action_type VARCHAR(40),
    IN p_user_id INT,
    IN p_limit INT
)
READS SQL DATA
BEGIN
    DECLARE v_limit INT DEFAULT 200;
    IF p_limit IS NOT NULL AND p_limit > 0 THEN
        SET v_limit = LEAST(p_limit, 500);
    END IF;

    SELECT
        l.id,
        l.user_id,
        COALESCE(u.full_name, l.user_name, 'Silinmiş Kullanıcı') AS user_name,
        COALESCE(u.email, l.user_email, '-') AS user_email,
        l.action_type,
        l.description,
        l.ip_address,
        l.created_at
    FROM activity_logs l
    LEFT JOIN users u ON u.id = l.user_id
    WHERE (p_action_type IS NULL OR p_action_type = '' OR l.action_type = p_action_type)
      AND (p_user_id IS NULL OR p_user_id = 0 OR l.user_id = p_user_id)
    ORDER BY l.created_at DESC, l.id DESC
    LIMIT v_limit;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_site_settings_get;

-- @@SPLIT@@
CREATE PROCEDURE sp_site_settings_get()
READS SQL DATA
BEGIN
    SELECT setting_key, setting_value, updated_at
    FROM site_settings
    ORDER BY setting_key ASC;
END;

-- @@SPLIT@@
DROP PROCEDURE IF EXISTS sp_site_setting_set;

-- @@SPLIT@@
CREATE PROCEDURE sp_site_setting_set(
    IN p_key VARCHAR(64),
    IN p_value VARCHAR(255)
)
MODIFIES SQL DATA
BEGIN
    INSERT INTO site_settings (setting_key, setting_value)
    VALUES (p_key, p_value)
    ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value);
END;
