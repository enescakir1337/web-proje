# 66 Vizite - Hatalı Park Araç İletişim Köprüsü

Araç sahiplerinin araçlarının ön veya arka camına yapıştırdıkları QR kod sayesinde; hatalı park, yol kapatma veya acil durumlarda diğer sürücü ve yayaların araç sahibini tek tıkla doğrudan arayabilmesini, WhatsApp'tan hazır şablon mesaj iletebilmesini veya SMS gönderebilmesini sağlayan pratik araç iletişim servisidir.

- **Ders:** Web Projesi Yönetimi (2026–2027 Güz Dönemi)
- **Başlangıç Adresi:** `http://localhost:8000` (veya `frontend/index.html`)
- **Teknoloji Yığını:** Saf **PHP 8** (Backend) + **Vanilla HTML5 / CSS3 / JavaScript** (Frontend) + **MySQL 8** (PDO; tüm veri işlemleri 36 saklı yordam çağrısıyla yapılır, `updated_at` alanları 4 tetikleyiciyle yönetilir). Dış kütüphane bağımlılığı (npm/composer) ve build adımı yoktur.

---

## İnceleme ve Test Hesapları (4 Seviyeli Yetki Hiyerarşisi)

Sistemde üstten alta **4 farklı hesap yetki seviyesi** (ve ek olarak oturumsuz **Misafir** erişimi) sunucu tarafında doğrulanarak çalışır:

| Yetki Seviyesi | E-posta | Şifre | Yapabildikleri | Sunucu Tarafında Engellenenler |
|---|---|---|---|---|
| **1. Üst Yönetici (Root)** | `root@66vizite.com` | `123456` | Admin paneline (`admin.html`) tam erişim: istatistikler, kullanıcı listesi, plan güncelleme, **rol değiştirme (`admin`/`user`)** ve **kullanıcı + veri silme**. | Kendi hesabını silemez veya rolünü düşüremez (`400`). |
| **2. Yönetici (Admin)** | `admin@66vizite.com` | `123456` | Admin panelinde istatistikleri görme, kullanıcı listeleme ve **üyelik planı güncelleme** (`free`/`pro`/`business`). | Rol değiştiremez, kullanıcı silemez ve `root` hesabına müdahale edemez (`403 Forbidden`). |
| **3. Pro Üye (`user` / `pro`)** | `demo@66vizite.com` | `123456` | Kullanıcı paneli (`dashboard.html`): profil düzenleme, şifre değiştirme, araç ekleme/düzenleme/silme, **QR vizit kartı oluşturma**, aktif/pasif yapma, yenileme, PNG indirme ve yazdırma. | Admin paneline ve yönetim API uçlarına erişemez (`403 Forbidden`); başkalarının araç/QR kayıtlarını değiştiremez. |
| **4. Ücretsiz Üye (`user` / `free`)** | `free@66vizite.com` | `123456` | Kullanıcı paneli (`dashboard.html`): profil düzenleme, şifre değiştirme, araç ekleme ve listeleme. | **QR vizit kartı oluşturamaz** (`POST /api/qr-codes` → `403 Forbidden`, Pro/Business plan gerektirir) ve admin paneline erişemez (`403 Forbidden`). |
| *(Ek: Misafir / Oturumsuz)* | *(Hesap gerekmez)* | *(Gerekmez)* | Ana sayfa (`index.html`), kayıt/giriş ve taranan QR iletişim kartı: [`qr.html?token=3e101283b75a5b14d0cf7c47d53ed242af735fb23aaed80b6b1d9709c226c6e2`](http://localhost:8000/qr.html?token=3e101283b75a5b14d0cf7c47d53ed242af735fb23aaed80b6b1d9709c226c6e2). | Tüm panel sayfaları ve oturum gerektiren API uçları engellenir (`401 Unauthorized`). |

---

## Kurulum ve Çalıştırma Adımları

### 1. Windows (Önerilen / Yerel PHP + MySQL ile)
1. MySQL sunucusunun çalıştığından emin olun (Laragon, XAMPP veya ayrı MySQL servisi).
2. Proje kök dizinindeki `baslat.bat` dosyasına çift tıklayarak çalıştırın. PHP'yi otomatik bulur ve `backend/database/kurulum.php` ile veritabanını hazırlar.
3. Tarayıcınız otomatik olarak `http://localhost:8000` adresinde açılacaktır.

**Varsayılan MySQL ayarları:** `vizite66` / `vizite` / `Vizite2026!` (root şifresiz). Farklı bir sunucu için `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASS`, `DB_ROOT_PASS` ortam değişkenlerini kullanın.

### 2. Yerel PHP CLI ile (Terminalden)
```bash
php backend/database/kurulum.php
php -S 0.0.0.0:8000 -t frontend backend/router.php
```
Tarayıcınızdan `http://localhost:8000` adresine gidin.

### 3. Linux / macOS (Docker ile)
```bash
./baslat.sh          # Sunucuyu başlatır
./baslat.sh durum    # Çalışma durumunu gösterir
./baslat.sh dur      # Sunucuyu durdurur
```

### 4. Paylaşımlı Hosting (Apache + `.htaccess`)
1. Tüm proje dosyalarını hostinginizin `public_html/` (veya document root) dizinine yükleyin.
2. MySQL veritabanı bağlantı bilgilerini ortam değişkenleriyle (`DB_HOST`, `DB_NAME`, `DB_USER`, `DB_PASS`) veya `backend/database/config.php` üzerinden ayarlayıp `backend/database/kurulum.php` betiğini çalıştırın.
3. Kök dizindeki `.htaccess` dosyası `/api/*` isteklerini `backend/api/index.php` ön denetleyicisine yönlendirir, `backend/` ve `.sql/.db` dosyalarına doğrudan erişimi engeller.

---

## Veritabanı ve Şema
- **Aktif Veritabanı:** MySQL 8 (`vizite66`, PDO). Bağlantı ayarları `backend/database/config.php` üzerinden ortam değişkenleriyle yönetilir.
- **İçe Aktarılabilir SQL (Teslim Dosyası):** `backend/database/66vizite_veritabani.sql` — tablolar, ilişkiler, saklı yordamlar, tetikleyiciler ve örnek veri tek dosyada. İçe aktarma: `mysql -u root -p < backend/database/66vizite_veritabani.sql` (veya MySQL Workbench → *Data Import*).
- **Şema, Saklı Yordamlar ve Tetikleyiciler:** `backend/database/schema.sql` (**8 tablo**, **36 saklı yordam**, **4 `BEFORE UPDATE` tetikleyici**). Kurulum/güncelleme: `php backend/database/kurulum.php` (tekrar çalıştırılabilir).
- **Doğrudan Sorgu Yasağı:** `backend/database/db.php` içindeki tüm veri işlemleri `CALL sp_*` ile saklı yordamlara devredilir; uygulama PHP dosyalarında doğrudan `SELECT`, `INSERT`, `UPDATE` veya `DELETE` sorgusu bulunmaz.
- **Örnek Veri:** `backend/database/veritabani_kurulum.sql` — 4 yetki seviyesindeki test hesaplarını, örnek araçları, satın almaları ve QR kayıtlarını içerir.

---

## Yetki ve Güvenlik Mimarisi
- **Sunucu Taraflı Oturum Doğrulama:** İstemciden gelen `user_id` veya rol bilgilerine güvenilmez. Tüm yetki denetimleri `vizite_session` (HttpOnly, SameSite=Lax) çerezinden okunan oturumla `backend/auth.php` (`require_user`, `require_pro_or_admin`, `require_admin`, `require_root`) üzerinden yürütülür.
- **Yetki Sınırları:**
  - `free` planındaki standart kullanıcılar `POST /api/qr-codes` isteğinde sunucu tarafından `403 Forbidden` ile engellenir.
  - `admin` rolü kullanıcı planı güncelleyebilir ancak rol değiştiremez, kullanıcı silemez ve `root` hesabını düzenleyemez (`403 Forbidden`).
  - Rol değiştirme ve kullanıcı silme yalnızca `root` rolüne aittir (`require_root()`).
- **Çevrimdışı QR Üretimi:** QR kodlar harici bir API servisine gönderilmeden istemci tarafında `frontend/vendor/qrcode.min.js` ile üretilir.
