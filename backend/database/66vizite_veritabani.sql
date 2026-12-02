-- ============================================================
-- 66 VIZITE - MySQL 8 Veritabani (iceri aktarilabilir tek dosya)
-- Icerik: 6 tablo + iliskiler (FK) + indeksler + 32 sakli yordam
--         + 3 tetikleyici + ornek veri
-- Kullanim: mysql -u root -p < 66vizite_veritabani.sql
--           (veya MySQL Workbench / phpMyAdmin ile Import)
-- Test hesaplarinin sifresi: 123456
-- ============================================================

DROP DATABASE IF EXISTS vizite66;
CREATE DATABASE vizite66 CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE vizite66;
SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- Uygulamanin kullandigi veritabani kullanicisi (backend/database/config.php)
CREATE USER IF NOT EXISTS 'vizite'@'localhost' IDENTIFIED BY 'Vizite2026!';
CREATE USER IF NOT EXISTS 'vizite'@'127.0.0.1' IDENTIFIED BY 'Vizite2026!';
GRANT ALL PRIVILEGES ON vizite66.* TO 'vizite'@'localhost';
GRANT ALL PRIVILEGES ON vizite66.* TO 'vizite'@'127.0.0.1';

-- ------------------------------------------------------------
-- 1) TABLOLAR (users, vehicles, purchases, qr_codes, login_attempts, password_resets)
-- ------------------------------------------------------------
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

CREATE TABLE IF NOT EXISTS login_attempts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    attempt_key VARCHAR(128) NOT NULL,
    attempted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS password_resets (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    token_hash VARCHAR(64) NOT NULL UNIQUE,
    expires_at DATETIME NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_resets_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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

CREATE TABLE IF NOT EXISTS site_settings (
    setting_key VARCHAR(64) PRIMARY KEY,
    setting_value VARCHAR(255) NOT NULL,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 2) INDEKSLER
-- ------------------------------------------------------------
ALTER TABLE users MODIFY role ENUM('root', 'admin', 'user') NOT NULL DEFAULT 'user';
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_vehicles_user ON vehicles(user_id);
CREATE INDEX idx_qr_token ON qr_codes(qr_token);
CREATE INDEX idx_purchases_user ON purchases(user_id);
CREATE INDEX idx_login_attempts ON login_attempts(attempt_key, attempted_at);
CREATE INDEX idx_resets_user ON password_resets(user_id);
CREATE INDEX idx_activity_logs_user ON activity_logs(user_id);
CREATE INDEX idx_activity_logs_action ON activity_logs(action_type);
CREATE INDEX idx_activity_logs_created ON activity_logs(created_at);

-- ------------------------------------------------------------
-- 3) TETIKLEYICILER (updated_at) ve 4) SAKLI YORDAMLAR (CALL sp_*)
-- ------------------------------------------------------------
DELIMITER $$

CREATE TRIGGER trg_users_before_update BEFORE UPDATE ON users
FOR EACH ROW SET NEW.updated_at = UTC_TIMESTAMP()$$

CREATE TRIGGER trg_vehicles_before_update BEFORE UPDATE ON vehicles
FOR EACH ROW SET NEW.updated_at = UTC_TIMESTAMP()$$

CREATE TRIGGER trg_qr_codes_before_update BEFORE UPDATE ON qr_codes
FOR EACH ROW SET NEW.updated_at = UTC_TIMESTAMP()$$

CREATE TRIGGER trg_site_settings_before_update BEFORE UPDATE ON site_settings
FOR EACH ROW SET NEW.updated_at = UTC_TIMESTAMP()$$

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
END$$

CREATE PROCEDURE sp_user_authenticate(IN p_email VARCHAR(150))
READS SQL DATA
BEGIN
    SELECT id, full_name, email, password_hash, salt, plan_tier, role, created_at
    FROM users WHERE email = p_email LIMIT 1;
END$$

CREATE PROCEDURE sp_user_get_all()
READS SQL DATA
BEGIN
    SELECT id, full_name, email, role, plan_tier, created_at FROM users ORDER BY id DESC;
END$$

CREATE PROCEDURE sp_user_get_by_id(IN p_id INT)
READS SQL DATA
BEGIN
    SELECT id, full_name, email, plan_tier, role, phone_number, occupation, created_at
    FROM users WHERE id = p_id LIMIT 1;
END$$

CREATE PROCEDURE sp_user_id_by_email(IN p_email VARCHAR(150))
READS SQL DATA
BEGIN
    SELECT id FROM users WHERE email = p_email LIMIT 1;
END$$

CREATE PROCEDURE sp_user_get_password(IN p_id INT)
READS SQL DATA
BEGIN
    SELECT password_hash, salt FROM users WHERE id = p_id LIMIT 1;
END$$

CREATE PROCEDURE sp_user_set_plan(IN p_id INT, IN p_plan VARCHAR(20))
MODIFIES SQL DATA
BEGIN
    UPDATE users SET plan_tier = p_plan WHERE id = p_id;
    SELECT ROW_COUNT() AS affected;
END$$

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
END$$

CREATE PROCEDURE sp_user_update_password(IN p_id INT, IN p_hash VARCHAR(255))
MODIFIES SQL DATA
BEGIN
    UPDATE users SET password_hash = p_hash WHERE id = p_id;
END$$

CREATE PROCEDURE sp_admin_user_update(IN p_id INT, IN p_role VARCHAR(20), IN p_plan VARCHAR(20))
MODIFIES SQL DATA
BEGIN
    UPDATE users SET role = p_role, plan_tier = p_plan WHERE id = p_id;
    SELECT ROW_COUNT() AS affected;
END$$

CREATE PROCEDURE sp_admin_user_delete(IN p_id INT)
MODIFIES SQL DATA
BEGIN
    DELETE FROM users WHERE id = p_id;
    SELECT ROW_COUNT() AS affected;
END$$

CREATE PROCEDURE sp_admin_stats()
READS SQL DATA
BEGIN
    SELECT
        (SELECT COUNT(*) FROM users) AS user_count,
        (SELECT COUNT(*) FROM vehicles) AS vehicle_count,
        (SELECT COUNT(*) FROM qr_codes WHERE is_active = 1) AS active_qr_count,
        (SELECT COALESCE(SUM(scan_count), 0) FROM qr_codes) AS total_scans;
END$$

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
END$$

CREATE PROCEDURE sp_vehicle_list(IN p_user_id INT)
READS SQL DATA
BEGIN
    SELECT * FROM vehicles WHERE user_id = p_user_id ORDER BY id DESC;
END$$

CREATE PROCEDURE sp_vehicle_find_by_plate(IN p_user_id INT, IN p_plate VARCHAR(20), IN p_exclude INT)
READS SQL DATA
BEGIN
    SELECT * FROM vehicles
    WHERE user_id = p_user_id AND plate_number = p_plate AND id <> p_exclude
    LIMIT 1;
END$$

CREATE PROCEDURE sp_vehicle_get_for_owner(IN p_id INT, IN p_user_id INT)
READS SQL DATA
BEGIN
    SELECT * FROM vehicles WHERE id = p_id AND user_id = p_user_id LIMIT 1;
END$$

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
END$$

CREATE PROCEDURE sp_vehicle_delete(IN p_id INT, IN p_user_id INT)
MODIFIES SQL DATA
BEGIN
    DELETE FROM vehicles WHERE id = p_id AND user_id = p_user_id;
    SELECT ROW_COUNT() AS affected;
END$$

CREATE PROCEDURE sp_purchase_list_by_user(IN p_user_id INT)
READS SQL DATA
BEGIN
    SELECT * FROM purchases WHERE user_id = p_user_id ORDER BY created_at DESC;
END$$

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
END$$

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
END$$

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
END$$

CREATE PROCEDURE sp_qr_get_active_by_token(IN p_token VARCHAR(64))
READS SQL DATA
BEGIN
    SELECT qc.*, v.plate_number, v.brand_model, v.color, v.owner_name,
           v.contact_phone AS vehicle_contact
    FROM qr_codes qc
    LEFT JOIN vehicles v ON v.id = qc.vehicle_id
    WHERE qc.qr_token = p_token AND qc.is_active = 1
    LIMIT 1;
END$$

CREATE PROCEDURE sp_qr_get_by_id(IN p_id INT)
READS SQL DATA
BEGIN
    SELECT qc.*, v.plate_number, v.brand_model, v.color, v.user_id,
           p.package_name, p.amount
    FROM qr_codes qc
    LEFT JOIN vehicles v ON v.id = qc.vehicle_id
    LEFT JOIN purchases p ON p.id = qc.purchase_id
    WHERE qc.id = p_id LIMIT 1;
END$$

CREATE PROCEDURE sp_qr_increment_scan(IN p_id INT)
MODIFIES SQL DATA
BEGIN
    UPDATE qr_codes SET scan_count = scan_count + 1
    WHERE id = p_id AND is_active = 1;
END$$

CREATE PROCEDURE sp_qr_set_active(IN p_id INT, IN p_user_id INT, IN p_active TINYINT(1))
MODIFIES SQL DATA
BEGIN
    UPDATE qr_codes
    SET is_active = p_active
    WHERE id = p_id
      AND vehicle_id IN (SELECT id FROM vehicles WHERE user_id = p_user_id);
    SELECT ROW_COUNT() AS affected;
END$$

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
END$$

CREATE PROCEDURE sp_qr_delete(IN p_id INT, IN p_user_id INT)
MODIFIES SQL DATA
BEGIN
    DELETE FROM qr_codes
    WHERE id = p_id
      AND vehicle_id IN (SELECT id FROM vehicles WHERE user_id = p_user_id);
    SELECT ROW_COUNT() AS affected;
END$$

CREATE PROCEDURE sp_rate_limit_record(IN p_key VARCHAR(128))
MODIFIES SQL DATA
BEGIN
    INSERT INTO login_attempts (attempt_key) VALUES (p_key);
    DELETE FROM login_attempts
    WHERE attempted_at < DATE_SUB(UTC_TIMESTAMP(), INTERVAL 1 DAY);
END$$

CREATE PROCEDURE sp_rate_limit_count(IN p_key VARCHAR(128), IN p_cutoff DATETIME)
READS SQL DATA
BEGIN
    SELECT COUNT(*) AS attempts
    FROM login_attempts
    WHERE attempt_key = p_key AND attempted_at >= p_cutoff;
END$$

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
END$$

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
END$$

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
END$$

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
END$$

CREATE PROCEDURE sp_site_settings_get()
READS SQL DATA
BEGIN
    SELECT setting_key, setting_value, updated_at
    FROM site_settings
    ORDER BY setting_key ASC;
END$$

CREATE PROCEDURE sp_site_setting_set(
    IN p_key VARCHAR(64),
    IN p_value VARCHAR(255)
)
MODIFIES SQL DATA
BEGIN
    INSERT INTO site_settings (setting_key, setting_value)
    VALUES (p_key, p_value)
    ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value);
END$$

DELIMITER ;

-- ------------------------------------------------------------
-- 5) ORNEK VERI (kullanicilar, araclar, satin almalar, QR kartlar)
--    root@66vizite.com / admin@66vizite.com / demo@66vizite.com / free@66vizite.com
-- ------------------------------------------------------------
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('1', 'Ahmet Yilmaz', 'ahmet@example.com', 'f3f6d61dbd16337fe52525ce642d00b489fc101bffe84c7b42ca506c3472e7d4311a5e275a698b7907d07aad24e2dae7f59658340f93621e82b3fd12aa552515', 'ec2324193357f8619268059bc0cd0d72', NULL, NULL, 'user', 'free', '2026-10-11 12:10:17', '2026-10-11 12:10:17');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('2', 'Enes Çakır', 'cakirenes494@gmail.com', 'be3c1187032400b9d810c44f24261e66c2a273f504b53f4ac82a3a5172848dde1d002bfdc1857d63c8162d161706ab90c121933e06a02fcd50d5b013a3cd84de', '1e1db25caac44665d64a04527a9552a4', NULL, NULL, 'user', 'free', '2026-10-11 12:12:08', '2026-10-11 12:12:08');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('3', 'Mahmut acar', 'ahaenkfamke@gmail.com', 'af21470404eec955a45903e8a7dc72a14ca15e65433eec4b4f70183d24efb86d197f89bed64fc64f146a0d32012906347d0a5b3d824addce0adf88d06c4a2a76', '2965f8c61baea9c98d326131243bfc51', NULL, NULL, 'user', 'pro', '2026-10-11 12:34:21', '2026-10-11 12:34:21');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('4', 'murathan usta', 'wdjnlakjlkfjan@gmail.com', '105afc26cb6e0d8ee2a8ea42a2e09cbd4f17803bc87e3c219c09489b239b4838b6f45d1f18bd63747e5d8b50a6a00354cfbd6b4d8bc8700e0207fd6ded65ecfd', '4f801c8b846fc4e8b0aa4704802ab08e', NULL, NULL, 'user', 'pro', '2026-10-12 16:03:54', '2026-10-12 16:03:54');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('5', 'Ahmet Yılmaz', 'ahmet@vizite.com', '$2y$10$FAfldy/h.9ZXcI4/nfZwIOk9w3aFrAvqH2kuxJt8XllMUARgmW7zm', 'ac698123b09eaf6ab35bbe454704b6ba', NULL, NULL, 'user', 'pro', '2026-10-12 16:24:44', '2026-10-12 16:24:44');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('6', 'Sadele Test', 'sadeletest_cd7786e6@ornek.com', '$2y$10$5IXApUglKF/HCsfd0f.bOufZf8IcXkzEqP7r2diU4UDjCsR0GGaSi', '5812623dbef6f5be7e87a44734c9d92e', NULL, NULL, 'user', 'pro', '2026-11-02 15:25:38', '2026-11-02 15:25:38');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('7', 'Enes Çakır', 'admin@gmail.com', '$2y$10$EcnulYRH/8PWeYO.BfPiCu5FWn.PjUkXSgv6Aqiifxoij6GreVYo6', '875062d7f30c1876a8bb0e0da777b6f5', NULL, NULL, 'admin', 'pro', '2026-11-04 20:35:36', '2026-11-04 20:35:36');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('8', 'Furkan Ölmez', 'babapro@gmail.com', '$2y$10$0A5Kn3uDcJUEpcf0pVWiY.bse6NvKaDrG7WBruiuNSQ2P21haqn1.', '9ccafb8e61d1a4338d767a4ebb0b7e7b', NULL, NULL, 'user', 'pro', '2026-11-04 22:23:24', '2026-11-04 22:23:24');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('9', 'Super Admin', 'superadmin@66vizite.com', '$2y$10$mUs5gOXY8ZrArvQXjkdfMeqDh1ZsWD0aTa8jF.tNNH/sGU5kB5FM2', 'e60d7f4a5fb010b9b99aa5cf6d46ba3a', NULL, NULL, 'admin', 'pro', '2026-11-04 23:13:46', '2026-11-04 23:13:46');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('10', 'Mahmut acar', 'mahmut@gmail.com', '$2y$10$C8C2siKpnEyuYLLUyiRdFe09h7a0H0W8d856qlWzjN69xcsBMEkHW', '94f649f4cb5f97991f549d3513779a6d', NULL, NULL, 'user', 'pro', '2026-11-05 06:42:20', '2026-11-05 06:42:20');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('31', 'Demo Kullanıcı', 'demo@66vizite.com', '$2y$10$LOkG4sstGKaDh3TwT2P8NeDTT3Bdfkv1rSKZAP7pvnr7N0F1LNRI.', '', NULL, NULL, 'user', 'pro', '2026-11-06 16:49:19', '2026-11-06 16:49:19');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('32', 'Sistem Yöneticisi', 'admin@66vizite.com', '$2y$10$nuFf3OTwnvPOTsPhbATNCeG2.JpcnR0Cae7cr4kZHVgcKKcqK0fWe', '', NULL, NULL, 'admin', 'pro', '2026-11-06 18:24:16', '2026-11-06 18:24:16');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('33', 'Root Yönetici', 'root@66vizite.com', '$2y$10$Q/1nB3EVkONxYpGHsZZDTe0r8ngdtD6ywjUFdKpsGdS6fkj0yg2jS', '', NULL, NULL, 'root', 'pro', '2026-11-07 12:40:44', '2026-11-07 12:40:44');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('34', 'Test_hesabı', 'test_user@gmail.com', '$2y$10$/c4qEC0pGmgoe19QDbjNceBgt1aDwveR8aGRYY5Fn4c7408lL6rAi', '9d192c88dc36cbf5c57fe9711504f22d', NULL, NULL, 'user', 'free', '2026-11-07 12:58:50', '2026-11-07 13:00:03');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('35', 'Enes Çakır', 'test@gmail.com', '$2y$10$8MzXPleQ930V9yQXsw8m1uZ4Js/49lJF8cQH4MeKGwxuqVa2z9Dia', '17ccf9196884840c5326f7e9d82090c3', '+905526566085', 'Emekli', 'user', 'pro', '2026-11-26 11:51:41', '2026-11-26 11:57:48');
INSERT IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier, created_at, updated_at) VALUES ('36', 'Ücretsiz Üye', 'free@66vizite.com', '$2y$10$LOkG4sstGKaDh3TwT2P8NeDTT3Bdfkv1rSKZAP7pvnr7N0F1LNRI.', '', '+905550001122', 'Öğrenci', 'user', 'free', '2026-11-26 12:00:00', '2026-11-26 12:00:00');
INSERT IGNORE INTO purchases (id, user_id, package_name, quantity, amount, status, created_at) VALUES ('1', '7', 'QR Vizit Paketi', '1', '299', 'completed', '2026-11-04 21:38:53');
INSERT IGNORE INTO purchases (id, user_id, package_name, quantity, amount, status, created_at) VALUES ('2', '7', 'QR Vizit Paketi', '1', '299', 'completed', '2026-11-04 21:56:09');
INSERT IGNORE INTO purchases (id, user_id, package_name, quantity, amount, status, created_at) VALUES ('3', '8', 'QR Vizit Paketi', '1', '299', 'completed', '2026-11-04 22:23:47');
INSERT IGNORE INTO purchases (id, user_id, package_name, quantity, amount, status, created_at) VALUES ('22', '35', 'QR Vizite Paketi (Pro)', '1', '299', 'completed', '2026-11-26 11:57:48');
INSERT IGNORE INTO vehicles (id, user_id, plate_number, brand_model, color, owner_name, contact_phone, created_at) VALUES ('5', '1', 'TEST123', 'Test Model', 'Beyaz', 'Test Kisi', '+905551234567', '2026-11-04 21:13:10');
INSERT IGNORE INTO vehicles (id, user_id, plate_number, brand_model, color, owner_name, contact_phone, created_at) VALUES ('10', '1', 'TEST123', 'Test Model', 'Beyaz', 'Test Kisi', '+905551234567', '2026-11-05 06:46:54');
INSERT IGNORE INTO vehicles (id, user_id, plate_number, brand_model, color, owner_name, contact_phone, created_at) VALUES ('12', '10', '38 ACR 220', 'Rks gtr50', 'Kırmızı', 'Enes Çakır', '+905356527253', '2026-11-05 07:32:30');
INSERT IGNORE INTO vehicles (id, user_id, plate_number, brand_model, color, owner_name, contact_phone, created_at) VALUES ('35', '31', '34 DEMO 001', 'Volkswagen Golf', 'Siyah', 'Demo Kullanici', '+905551112233', '2026-11-06 16:49:19');
INSERT IGNORE INTO vehicles (id, user_id, plate_number, brand_model, color, owner_name, contact_phone, created_at) VALUES ('36', '31', '34 DEMO 002', 'Fiat Egea', 'Beyaz', 'Demo Kullanici', '+905551112233', '2026-11-06 18:21:28');
INSERT IGNORE INTO vehicles (id, user_id, plate_number, brand_model, color, owner_name, contact_phone, created_at) VALUES ('37', '31', '06 DEMO 003', 'Renault Megane', 'Gri', 'Demo Kullanici', '+905551112233', '2026-11-06 18:21:28');
INSERT IGNORE INTO vehicles (id, user_id, plate_number, brand_model, color, owner_name, contact_phone, created_at) VALUES ('39', '35', '32 AGN 655', 'TESLA MODEL Y', 'Beyaz', 'Enes Çakır', '+905526566085', '2026-11-26 11:57:19');
INSERT IGNORE INTO vehicles (id, user_id, plate_number, brand_model, color, owner_name, contact_phone, created_at) VALUES ('40', '36', '66 FREE 001', 'Toyota Corolla', 'Gri', 'Ücretsiz Üye', '+905550001122', '2026-11-26 12:05:00');
INSERT IGNORE INTO qr_codes (id, vehicle_id, qr_token, is_active, scan_count, purchase_id, call_number, auto_message, created_at) VALUES ('7', '10', '3e101283b75a5b14d0cf7c47d53ed242af735fb23aaed80b6b1d9709c226c6e2', '1', '0', NULL, '+905551234567', 'Test mesajı', '2026-11-05 06:54:41');
INSERT IGNORE INTO qr_codes (id, vehicle_id, qr_token, is_active, scan_count, purchase_id, call_number, auto_message, created_at) VALUES ('10', '12', '1cb14cf5c1b64920356ef491d6c5d08889043afd2678903cb4387af114a39b7d', '1', '2', NULL, '+905526566085', 'Merhaba, aracınız hatalı park veya engelleme nedeniyle bir sorun oluştu. Lütfen aracınızı hareket ettirir misiniz. Teşekkürler.', '2026-11-05 07:32:44');
INSERT IGNORE INTO qr_codes (id, vehicle_id, qr_token, is_active, scan_count, purchase_id, call_number, auto_message, created_at) VALUES ('11', '12', '5c4506353970a586f8554ab2f9af29237fefa30ff03cc6cdc418403b90556ee0', '1', '0', NULL, '+905356527253', 'Merhaba, aracınız hatalı park veya engelleme nedeniyle bir sorun oluştu. Lütfen aracınızı hareket ettirir misiniz. Teşekkürler.', '2026-11-05 07:45:36');
INSERT IGNORE INTO qr_codes (id, vehicle_id, qr_token, is_active, scan_count, purchase_id, call_number, auto_message, created_at) VALUES ('23', '35', '4fb0df9b22aae7bb623b1f5dd4fb6ec05e09b9f1ef5741902a331a7ff13fd61a', '1', '0', NULL, '+905551112233', 'Demo otomatik mesaj', '2026-11-06 16:49:19');
INSERT IGNORE INTO qr_codes (id, vehicle_id, qr_token, is_active, scan_count, purchase_id, call_number, auto_message, created_at) VALUES ('24', '36', 'd668481118e6b3e18520e10fd20a30b4b6aecc4fd1452ee65266c97c4f6721e0', '1', '0', NULL, '+905551112233', 'Demo mesaj', '2026-11-06 18:21:28');
INSERT IGNORE INTO qr_codes (id, vehicle_id, qr_token, is_active, scan_count, purchase_id, call_number, auto_message, created_at) VALUES ('25', '37', '4cddcc19e50cd6a246d609b31411b3a060dbba652ca090ec74bedecf86134d36', '1', '0', NULL, '+905551112233', 'Demo mesaj', '2026-11-06 18:21:28');
INSERT IGNORE INTO qr_codes (id, vehicle_id, qr_token, is_active, scan_count, purchase_id, call_number, auto_message, created_at) VALUES ('26', '35', '798321aa97bfb4e965246309e6ec63d6048523f0ff875a2dc5778a41fa2ad98d', '1', '0', NULL, '+905551112233', 'Merhaba, aracınız hatalı park veya engelleme nedeniyle bir sorun oluştu. Lütfen aracınızı hareket ettirir misiniz. Teşekkürler.', '2026-11-06 18:28:28');
INSERT IGNORE INTO qr_codes (id, vehicle_id, qr_token, is_active, scan_count, purchase_id, call_number, auto_message, created_at) VALUES ('27', '35', '7ffd5fc222ace8b7422ae9d416c031071d4cb236b258101771e9e0a45b7200ae', '1', '2', NULL, '+905551112233', 'Merhaba, aracınız hatalı park veya engelleme nedeniyle bir sorun oluştu. Lütfen aracınızı hareket ettirir misiniz. Teşekkürler.', '2026-11-06 19:18:34');
INSERT IGNORE INTO qr_codes (id, vehicle_id, qr_token, is_active, scan_count, purchase_id, call_number, auto_message, created_at) VALUES ('28', '39', '7e6fe7f92fb5414a219e10cf26868c0ec9837ae8bfebc3e75224066c4fb57c8b', '1', '1', '22', '+905526566085', 'Merhaba, aracınız hatalı park veya engelleme nedeniyle bir sorun oluştu. Lütfen aracınızı hareket ettirir misiniz. Teşekkürler.', '2026-11-26 11:57:48');
INSERT IGNORE INTO activity_logs (id, user_id, user_name, user_email, action_type, description, ip_address, created_at) VALUES ('1', '31', 'Demo Kullanıcı', 'demo@66vizite.com', 'register', 'Yeni kullanıcı kaydı oluşturuldu (demo@66vizite.com)', '127.0.0.1', '2026-11-06 16:49:19');
INSERT IGNORE INTO activity_logs (id, user_id, user_name, user_email, action_type, description, ip_address, created_at) VALUES ('2', '31', 'Demo Kullanıcı', 'demo@66vizite.com', 'vehicle_add', '34 DEMO 001 plakalı araç sisteme eklendi', '127.0.0.1', '2026-11-06 16:49:25');
INSERT IGNORE INTO activity_logs (id, user_id, user_name, user_email, action_type, description, ip_address, created_at) VALUES ('3', '31', 'Demo Kullanıcı', 'demo@66vizite.com', 'qr_create', '34 DEMO 001 plakalı araç için QR vizit kartı oluşturuldu', '127.0.0.1', '2026-11-06 16:50:00');
INSERT IGNORE INTO activity_logs (id, user_id, user_name, user_email, action_type, description, ip_address, created_at) VALUES ('4', '35', 'Enes Çakır', 'test@gmail.com', 'register', 'Yeni kullanıcı kaydı oluşturuldu (test@gmail.com)', '127.0.0.1', '2026-11-26 11:51:41');
INSERT IGNORE INTO activity_logs (id, user_id, user_name, user_email, action_type, description, ip_address, created_at) VALUES ('5', '35', 'Enes Çakır', 'test@gmail.com', 'vehicle_add', '32 AGN 655 plakalı araç sisteme eklendi', '127.0.0.1', '2026-11-26 11:57:19');
INSERT IGNORE INTO activity_logs (id, user_id, user_name, user_email, action_type, description, ip_address, created_at) VALUES ('6', '35', 'Enes Çakır', 'test@gmail.com', 'purchase', 'QR Vizite Paketi (Pro) satın alındı (299.00 TL)', '127.0.0.1', '2026-11-26 11:57:48');
INSERT IGNORE INTO activity_logs (id, user_id, user_name, user_email, action_type, description, ip_address, created_at) VALUES ('7', '35', 'Enes Çakır', 'test@gmail.com', 'qr_create', '32 AGN 655 plakalı araç için QR vizit kartı oluşturuldu', '127.0.0.1', '2026-11-26 11:57:50');
INSERT IGNORE INTO activity_logs (id, user_id, user_name, user_email, action_type, description, ip_address, created_at) VALUES ('8', '36', 'Ücretsiz Üye', 'free@66vizite.com', 'register', 'Yeni kullanıcı kaydı oluşturuldu (free@66vizite.com)', '127.0.0.1', '2026-11-26 12:00:00');
INSERT IGNORE INTO site_settings (setting_key, setting_value) VALUES ('hero_line1', 'Hatalı parkta');
INSERT IGNORE INTO site_settings (setting_key, setting_value) VALUES ('hero_line2', 'anında iletişim.');
INSERT IGNORE INTO site_settings (setting_key, setting_value) VALUES ('hero_highlight', 'QR''ı okut, araç sahibine hemen ulaş');
