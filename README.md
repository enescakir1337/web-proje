# 66 Vizite - Hatalı Park Araç İletişim Köprüsü

Araç sahiplerinin araçlarının ön veya arka camına yapıştırdıkları QR kod sayesinde; hatalı park, yol kapatma veya acil durumlarda diğer sürücü ve yayaların araç sahibini tek tıkla doğrudan arayabilmesini, WhatsApp'tan hazır şablon mesaj iletebilmesini veya SMS gönderebilmesini sağlayan pratik araç iletişim servisidir.

- **Ders:** Web Projesi Yönetimi (2026–2027 Güz Dönemi)
- **Başlangıç Adresi:** `http://localhost:8000` (veya `frontend/index.html`)
- **Teknoloji Yığını:** Saf **PHP 8** (Backend) + **Vanilla HTML5 / CSS3 / JavaScript** (Frontend) + **SQLite** (PDO Veritabanı). Dış kütüphane bağımlılığı (npm/composer) ve build adımı yoktur.

---

## İnceleme ve Test Hesapları

Hocanın incelemesi için sistemde 4 farklı erişim düzeyine ait hazır test hesapları tanımlanmıştır:

| Erişim Düzeyi / Rol | E-posta | Şifre | Yetki Sınırları ve İnceleme Kapsamı |
|---|---|---|---|
| **Root Admin (Üst Yönetici)** | `root@66vizite.com` | `123456` | Admin paneline (`admin.html`) tam erişim. İstatistikler, kullanıcı listesi, kullanıcı planı değiştirme, **kullanıcı rolü atama (admin/user)** ve **kullanıcı silme**. |
| **Admin (Sistem Yöneticisi)** | `admin@66vizite.com` | `123456` | Admin paneline (`admin.html`) kısıtlı erişim. İstatistikleri görme, kullanıcı listeleme ve **üyelik planı güncelleme**. Güvenlik gereği *kullanıcı silemez* ve *rol değiştiremez*. |
| **Kullanıcı / Üye (user)** | `demo@66vizite.com` | `123456` | Kullanıcı paneli (`dashboard.html`). Profil düzenleme, şifre değiştirme, araç ekleme/düzenleme/silme, QR kod üretme, indirme ve yazdırma. Admin sayfasına erişemez (otomatik yönlendirilir). |
| **Misafir (Ziyaretçi)** | *(Hesap gerekmez)* | *(Gerekmez)* | Oturumsuz gezinme: Tanıtım sayfası (`index.html`), nasıl çalışır, fiyatlandırma ve örnek taranan QR kartı: [`qr.html?token=demo-qr-token-34demo001`](http://localhost:8000/qr.html?token=demo-qr-token-34demo001). Panellere doğrudan erişemez. |

---

## Ekran Görüntüleri

Tüm ekran görüntüleri numaralandırılmış olarak `docs/` klasöründe yer almaktadır:

| Ekran | Açıklama |
|---|---|
| [Ana Sayfa](docs/landing.png) | Karşılama ve tanıtım sayfası; ortak giriş/kayıt modalı |
| [Kayıt Sayfası](docs/register.png) | Üye kayıt ekranı (varsayılan `user` rolü ve `free` plan ile başlar) |
| [QR Tarama Sayfası](docs/qr-tarama.png) | QR okutan misafirin gördüğü iletişim kartı (Ara, WhatsApp, SMS) |
| [Panel — Profil & Üyelik](docs/dashboard-profil.png) | Profil bilgileri, profil/şifre güncelleme, araç listesi |
| [Panel — Araçlarım](docs/dashboard-araclar.png) | Araç ekleme; kart üzerinden anlık düzenleme ve silme |
| [Panel — QR Oluşturma](docs/dashboard-qr-olusturma.png) | Araç seçip numara ve otomatik mesajla QR vizit üretme |
| [Panel — QR Sonucu](docs/dashboard-qr-basari.png) | Kart oluştuğunda önizleme, PNG indirme ve yazdırma |
| [Panel — QR Kartlarım](docs/dashboard-qr-kartlarim.png) | Üretilen tüm kartlar; aktif/pasif yapma, token yenileme, silme |
| [Panel — Mobil Görünüm](docs/dashboard-mobil.png) | Mobil uyumlu duyarlı (responsive) tasarım |
| [Admin Paneli](docs/admin-panel.png) | İstatistikler, rol/plan yönetimi ve kullanıcı silme |

---

## Kurulum ve Çalıştırma Adımları

### 1. Windows (Önerilen / Yerel PHP ile)
1. Proje kök dizinindeki `baslat.bat` dosyasına çift tıklayarak çalıştırın. (Laragon, XAMPP veya sistem PATH'indeki PHP 8.x'i otomatik bulur).
2. Tarayıcınız otomatik olarak `http://localhost:8000` adresinde açılacaktır.

### 2. Yerel PHP CLI ile (Terminalden)
```bash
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
2. `backend/database/` klasörünün ve `66Vizite.db` dosyasının yazılabilir (755/644 veya 777) olduğundan emin olun.
3. Kök dizindeki `.htaccess` dosyası API isteklerini `/api/*` -> `backend/api/index.php` tek rotasına yönlendirir.

---

## Veritabanı ve Şema
- **Aktif Veritabanı:** `backend/database/66Vizite.db` (SQLite PDO).
- **Kurulum ve Örnek Veri SQL Dosyası:** `backend/database/veritabani_kurulum.sql`. Bu dosya tüm tablo tanımlarını (`users`, `vehicles`, `purchases`, `qr_codes`, `login_attempts`, `password_resets`) ve yukarıda belirtilen test hesaplarına ait hazır `INSERT` verilerini içerir.

---

## Rol ve Yetki Güvenliği (4 Düzey)
- **Doğrudan Adres Engelleme:** `admin.html` veya `dashboard.html` sayfalarına doğrudan URL ile girildiğinde JavaScript ve API oturum kontrolleri anında devreye girer; yetkisiz kullanıcılar ana sayfaya (`index.html`) yönlendirilir.
- **API Düzeyinde Güvenlik:** İstemciden gelen `user_id` parametrelerine asla güvenilmez. Tüm veri okuma ve yazma işlemleri sunucu tarafındaki `vizite_session` çerezinden okunan doğrulanmış oturum kimliği ile filtrelenir (`ON DELETE CASCADE`).
- **Yetki Ayrımı:** `admin` rolü kullanıcıların planlarını değiştirebilir ancak başka kullanıcıları silemez veya rol atayamaz (403 döner). Bu kritik işlemler yalnızca `root` rolüne tahsis edilmiştir.

---

## Bilinen Eksiklikler ve Final Aşaması Planı (Vize Kapsamı Dışı)
- **Web Üzerinden Doğrudan SMS API Gateway:** Vize aşamasında arama, WhatsApp ve SMS eylemleri mobil cihazların yerel iletişim protokolleriyle (tel:, wa.me, sms:) doğrudan çalışmaktadır. Final sürümünde kullanıcının telefon uygulamasına geçmeden doğrudan web sayfası üzerinden SMS gönderebileceği bir SMS gateway API entegrasyonu (Netgsm) planlanmaktadır.
- **Gerçek Ödeme Altyapısı:** Vize sürümünde plan yükseltme mock (simüle) satın alma kaydı (`purchases` tablosu) üzerinden işlemektedir. Finalde Iyzico/ParamPOS entegrasyonu hedeflenmektedir.
- **Çoklu Dil Desteği:** Sistem şu an Türkçe (UTF-8) olarak kodlanmıştır; İngilizce dil desteği final planına bırakılmıştır.
