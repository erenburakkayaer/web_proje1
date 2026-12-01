# 66 Vizite - Hatalı Park Araç İletişim Köprüsü

Araç sahiplerinin araçlarının ön veya arka camına yapıştırdıkları QR kod sayesinde; hatalı park, yol kapatma veya acil durumlarda diğer sürücü ve yayaların araç sahibini tek tıkla doğrudan arayabilmesini, WhatsApp'tan hazır şablon mesaj iletebilmesini veya SMS gönderebilmesini sağlayan pratik araç iletişim servisidir.

- **Ders:** Web Projesi Yönetimi (2026–2027 Güz Dönemi)
- **Başlangıç Adresi:** `http://localhost:8000` (veya `frontend/index.html`)
- **Teknoloji Yığını:** Saf **PHP 8** (Backend) + **Vanilla HTML5 / CSS3 / JavaScript** (Frontend) + **MySQL 8** (PDO; tüm veri işlemleri saklı yordam çağrılarıyla yapılır, `updated_at` alanları tetikleyicilerle yönetilir). Dış kütüphane bağımlılığı (npm/composer) ve build adımı yoktur.

---

## Final Teslim Dosyaları

- **Final raporu:** `Grup05_66Vizite_Final_Raporu.docx` — hocanın final rapor kurallarına göre hazırlanmıştır (otomatik içindekiler, ayrı şekil/tablo listeleri, Simge ve Kısaltmalar, ER diyagramı, saklı yordam/tetikleyici anlatımı, üstten alta 4 seviyeli yetki tablosu, IEEE kaynakça).
- **Final sunumu:** `Grup05_66Vizite_Final_Sunumu.pptx` — 8 slayt; 4. slaytta başlıkta grup üyeleri, solda sayfa geçişi GIF'i, sağda PHP/JavaScript/MySQL/HTML-CSS simgeleri yer alır.
- `Grup05_66Vizite_Vize_Raporu.docx/pdf` yalnızca vize aşamasının geçmiş teslimidir; final değerlendirmede final raporu esas alınmalıdır.

---

## İnceleme ve Test Hesapları (4 Farklı Yetki Seviyesi)

Hocanın incelemesi için sistemde yukarıdan aşağıya 4 farklı yetki seviyesine ait 4 ayrı test hesabı tanımlanmıştır:

| Seviye | Rol | E-posta | Şifre | Yapabildiği ve Yapamadığı İşlemler |
|---|---|---|---|---|
| **Seviye 4** | **Root (Üst Yönetici)** | `root@66vizite.com` | `123456` | Admin paneline (`admin.html`) tam erişim. İstatistikler, kullanıcı listesi, plan değiştirme, **kullanıcı rolü atama (`user`/`moderator`/`admin`)** ve **kullanıcı silme**. |
| **Seviye 3** | **Admin (Sistem Yöneticisi)** | `admin@66vizite.com` | `123456` | Admin paneline erişim. İstatistikleri görme, kullanıcı listeleme ve yalnızca alt seviyedekilerin (`moderator`/`user`) **üyelik planını güncelleme**. *Rol değiştiremez, kullanıcı silemez, üst/eşit yetkiye müdahale edemez (403).* |
| **Seviye 2** | **Moderator (Denetmen)** | `moderator@66vizite.com` | `123456` | Admin paneline **salt-okunur (görüntüleme)** erişimi. Sistem istatistiklerini ve kullanıcı listesini inceler. *Başkasının planını güncelleyemez, rol değiştiremez ve kullanıcı silemez (403); yalnızca kendi planını yükseltebilir.* |
| **Seviye 1** | **User (Standart Üye)** | `demo@66vizite.com` | `123456` | Yalnızca kendi kullanıcı paneline (`dashboard.html`) erişir; kendi profilini, araçlarını ve QR kodlarını yönetir. *Admin paneline ve yönetim API'lerine erişemez (403).* |

*(Ayrıca giriş yapmamış ziyaretçiler de taranan QR kartını [`qr.html?token=3e101283b75a5b14d0cf7c47d53ed242af735fb23aaed80b6b1d9709c226c6e2`](http://localhost:8000/qr.html?token=3e101283b75a5b14d0cf7c47d53ed242af735fb23aaed80b6b1d9709c226c6e2) üzerinden açıp arama/WhatsApp/SMS ile araç sahibine ulaşabilir.)*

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
2. `backend/database/` klasörünün ve `66Vizite.db` dosyasının yazılabilir (755/644 veya 777) olduğundan emin olun.
3. Kök dizindeki `.htaccess` dosyası API isteklerini `/api/*` -> `backend/api/index.php` tek rotasına yönlendirir.

---

## Veritabanı ve Şema
- **Aktif Veritabanı:** MySQL `vizite66` (PDO). Bağlantı ayarları `backend/database/config.php` üzerinden ortam değişkenleriyle yapılır.
- **Şema, Saklı Yordamlar ve Tetikleyiciler:** `backend/database/schema.sql` (32 saklı yordam + 3 `updated_at` tetikleyicisi). Kurulum/güncelleme: `php backend/database/kurulum.php` (tekrar tekrar çalıştırılabilir).
- **Uygulama kodu:** `backend/database/db.php` içindeki tüm işlemler `CALL ...` ile saklı yordamlara devredilir; uygulama PHP dosyalarında doğrudan veri sorgusu bulunmaz.
- **Örnek Veri:** `backend/database/veritabani_kurulum.sql` — eski SQLite veritabanından aktarılan kullanıcı, araç, satın alma ve QR kayıtlarını içerir.
- **Eski Yedek:** `backend/database/66Vizite.db` yalnızca referans için bırakılmıştır; uygulama artık bu dosyayı kullanmaz.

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
