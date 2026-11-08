-- ========================================================
-- 66 Vizite - Veritabanı Kurulum ve Örnek Veri Dökümü
-- Web Projesi Yönetimi (2026-2027 Güz Dönemi)
-- ========================================================

PRAGMA foreign_keys = ON;

-- 1. KULLANICILAR TABLOSU (users)
CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    salt VARCHAR(64) DEFAULT '',
    phone_number VARCHAR(20) DEFAULT NULL,
    occupation VARCHAR(100) DEFAULT NULL,
    role VARCHAR(20) DEFAULT 'user' CHECK(role IN ('root', 'admin', 'member', 'business', 'user')),
    plan_tier VARCHAR(20) DEFAULT 'free' CHECK(plan_tier IN ('free', 'pro', 'business')),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 2. ARAÇLAR TABLOSU (vehicles)
CREATE TABLE IF NOT EXISTS vehicles (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER NOT NULL,
    plate_number VARCHAR(20) NOT NULL,
    brand_model VARCHAR(100) DEFAULT NULL,
    color VARCHAR(50) DEFAULT NULL,
    owner_name VARCHAR(150) DEFAULT NULL,
    contact_phone VARCHAR(30) DEFAULT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- 3. PAKET SATIN ALMALAR (purchases)
CREATE TABLE IF NOT EXISTS purchases (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER NOT NULL,
    package_name VARCHAR(50) NOT NULL,
    quantity INTEGER DEFAULT 1,
    amount DECIMAL(10,2) DEFAULT 0,
    status VARCHAR(20) DEFAULT 'completed' CHECK(status IN ('pending', 'completed', 'cancelled')),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- 4. QR KODLAR TABLOSU (qr_codes)
CREATE TABLE IF NOT EXISTS qr_codes (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    vehicle_id INTEGER NOT NULL,
    qr_token VARCHAR(64) NOT NULL UNIQUE,
    is_active INTEGER DEFAULT 1 CHECK(is_active IN (0, 1)),
    scan_count INTEGER DEFAULT 0,
    purchase_id INTEGER DEFAULT NULL,
    call_number VARCHAR(30) DEFAULT NULL,
    auto_message TEXT DEFAULT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE CASCADE,
    FOREIGN KEY (purchase_id) REFERENCES purchases(id) ON DELETE SET NULL
);

-- 5. GİRİŞ DENEMELERİ (login_attempts - Rate Limit)
CREATE TABLE IF NOT EXISTS login_attempts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    attempt_key VARCHAR(128) NOT NULL,
    attempted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 6. ŞİFRE SIFIRLAMA TALEPLERİ (password_resets)
CREATE TABLE IF NOT EXISTS password_resets (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER NOT NULL,
    token_hash VARCHAR(64) NOT NULL UNIQUE,
    expires_at DATETIME NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- İndeksler
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_vehicles_user ON vehicles(user_id);
CREATE INDEX IF NOT EXISTS idx_qr_token ON qr_codes(qr_token);
CREATE INDEX IF NOT EXISTS idx_purchases_user ON purchases(user_id);
CREATE INDEX IF NOT EXISTS idx_login_attempts ON login_attempts(attempt_key, attempted_at);

-- ========================================================
-- ÖRNEK VE TEST VERİLERİ (Tüm hesapların şifresi: 123456)
-- bcrypt hash: $2y$10$FAfldy/h.9ZXcGZ.919B1.z90iT3OaHwT50GsmBvI8j99s9.e23jK
-- ========================================================

-- Örnek Hesap 1: Üst Yönetici (Root Admin)
INSERT OR IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier)
VALUES (101, 'Root Yönetici', 'root@66vizite.com', '$2y$10$FAfldy/h.9ZXcGZ.919B1.z90iT3OaHwT50GsmBvI8j99s9.e23jK', '', '+905550000001', 'Sistem Mimarı', 'root', 'pro');

-- Örnek Hesap 2: Sistem Yöneticisi (Admin)
INSERT OR IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier)
VALUES (102, 'Sistem Yöneticisi', 'admin@66vizite.com', '$2y$10$FAfldy/h.9ZXcGZ.919B1.z90iT3OaHwT50GsmBvI8j99s9.e23jK', '', '+905550000002', 'Moderatör', 'admin', 'pro');

-- Örnek Hesap 3: Standart Kullanıcı (Demo Kullanıcı)
INSERT OR IGNORE INTO users (id, full_name, email, password_hash, salt, phone_number, occupation, role, plan_tier)
VALUES (103, 'Demo Kullanıcı', 'demo@66vizite.com', '$2y$10$FAfldy/h.9ZXcGZ.919B1.z90iT3OaHwT50GsmBvI8j99s9.e23jK', '', '+905551112233', 'Mühendis', 'user', 'pro');

-- Demo Kullanıcıya Ait Örnek Satın Alma
INSERT OR IGNORE INTO purchases (id, user_id, package_name, quantity, amount, status)
VALUES (101, 103, 'Pro Paket', 1, 299.00, 'completed');

-- Demo Kullanıcıya Ait Örnek Araçlar
INSERT OR IGNORE INTO vehicles (id, user_id, plate_number, brand_model, color, owner_name, contact_phone)
VALUES (101, 103, '34 DEMO 001', 'Volkswagen Golf', 'Siyah', 'Demo Kullanıcı', '+905551112233');

INSERT OR IGNORE INTO vehicles (id, user_id, plate_number, brand_model, color, owner_name, contact_phone)
VALUES (102, 103, '06 DEMO 002', 'Fiat Egea', 'Beyaz', 'Demo Kullanıcı', '+905551112233');

-- Demo Araç İçin Canlı QR Kartı (Taranabilir Örnek)
INSERT OR IGNORE INTO qr_codes (id, vehicle_id, qr_token, is_active, scan_count, purchase_id, call_number, auto_message)
VALUES (101, 101, 'demo-qr-token-34demo001', 1, 5, 101, '+905551112233', 'Merhaba, aracınız hatalı park veya acil durum nedeniyle bildirim aldı. Lütfen kontrol ediniz.');
