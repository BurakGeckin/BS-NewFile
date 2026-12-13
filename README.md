<div align="center">

<img src="docs/screenshots/hero-banner.png" alt="BS: New File — macOS Finder Sağ Tık & Üst Menü Yeni Dosya Oluşturucu" width="100%" />

<br />

[![Son Sürümü İndir (.DMG)](https://img.shields.io/badge/%E2%AC%87%EF%B8%8F%20%C4%B0ND%C4%B0R%20%2F%20DOWNLOAD-BS--NewFile--1.0.dmg-0EA5E9?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/BurakGeckin/BS-NewFile/releases/latest)
[![Sürüm](https://img.shields.io/badge/version-1.0-38BDF8?style=for-the-badge)](https://github.com/BurakGeckin/BS-NewFile/releases)
[![macOS](https://img.shields.io/badge/macOS-13.0%2B%20(Ventura%20%E2%86%92%20Tahoe)-1E293B?style=for-the-badge&logo=apple)](https://github.com/BurakGeckin/BS-NewFile)
[![Universal](https://img.shields.io/badge/Universal-Apple%20Silicon%20%26%20Intel-6366F1?style=for-the-badge)](https://github.com/BurakGeckin/BS-NewFile)
[![Lisans](https://img.shields.io/badge/license-MIT-34D399?style=for-the-badge)](LICENSE)

<p align="center">
  <b>macOS Finder’da eksik olan Sağ Tık → Yeni Dosya özelliğini, üst menü çubuğu başlatıcısı, hazır ofis/kod şablonları, panodan dosyaya kayıt ve özelleştirilebilir renk temalarıyla Mac’inize kazandıran ücretsiz, %100 yerel ve açık kaynaklı araç.</b>
</p>

<p align="center">
  <a href="#-ekran-görüntüleri--screenshots">📸 Ekran Görüntüleri</a> •
  <a href="#-kurulum-dmg">📦 Kurulum (.DMG)</a> •
  <a href="#-özellikler">⚡ Özellikler</a> •
  <a href="#️-güvenlik-ve-gizlilik-sözü">🛡️ Güvenlik Sözü</a> •
  <a href="#-english">🇬🇧 English</a> •
  <a href="#️-kaynak-koddan-derleme--build-from-source">🛠️ Derleme</a>
</p>

</div>

---

## 📸 Ekran Görüntüleri / Screenshots

### 1. Genel Ayarlar, Görünüm Modu, 6 Renk Teması & Üst Menü Çubuğu
> Yeniden başlatma gerektirmeyen anlık **Türkçe / İngilizce** dil seçimi, **Sistem / Koyu / Açık** görünüm modları, hem uygulamayı hem de Finder sağ tık menüsü simgelerini renklendiren **6 yüksek kontrastlı tema** ve 3 farklı **Üst Menü Çubuğu** rozet stili tek ekranda.

<p align="center">
  <img src="docs/screenshots/01-general-themes.png" alt="BS: New File Genel ve Tema Ayarları" width="96%" />
</p>

---

### 2. Dosya Türleri, Ofis Belgeleri & Kod Şablon Düzenleyicisi
> Kutudan çıktığı anda hazır gelen **Word (`.docx`)**, **Excel (`.xlsx`)**, **PDF (`.pdf`)**, **Metin (`.txt`)**, **Markdown (`.md`)**, **JSON (`.json`)**, **HTML**, **Python**, **Shell Betiği (`.sh`)** ve **Zengin Metin (`.rtf`)** şablonları; satır içi başlangıç metni düzenleyicisi ve **Dosyadan Şablon Ekle…** desteği.

<p align="center">
  <img src="docs/screenshots/02-file-types.png" alt="BS: New File Dosya Türleri ve Şablon Düzenleyici" width="96%" />
</p>

---

### 3. Finder Sağ Tık Menüsü Canlı Önizleme & Etkin Klasör Yönetimi
> Finder sağ tık menüsünde görünen başlığı (*Yeni Dosya / New File*) ve simge renk temasını gerçek zamanlı önizlemeyle özelleştirin; menünün etkin olacağı kullanıcı klasörlerini (`/Users`), harici diskleri (`/Volumes`) veya özel çalışma dizinlerini yönetin.

<p align="center">
  <img src="docs/screenshots/03-finder-preview.png" alt="BS: New File Finder Bağlantısı ve Canlı Önizleme" width="96%" />
</p>

---

### 4. Panodan Dosyaya Kayıt & Akıllı Tarih/Metin Değişkenleri
> Kopyaladığınız metni doğrudan **`.txt`**, kopyaladığınız görseli ise otomatik **`.png`** dosyası olarak kaydedin; önerilen dosya adlarında ve metin şablonlarında `{{date}}`, `{{time}}`, `{{year}}`, `{{user}}`, `{{uuid}}` ve `{{filename}}` değişkenleriyle otomatik adlandırma yapın.

<p align="center">
  <img src="docs/screenshots/04-behavior-variables.png" alt="BS: New File Davranış ve Akıllı Değişkenler" width="96%" />
</p>

---

### 5. GitHub Güncelleme Sistemi, Hakkında & İlk Açılış Karşılama Rehberi
> `GitHub Releases` üzerinden çalışan otomatik ve manuel sürüm kontrolü, açık kaynak bağlantıları ve yalnızca ilk açılışta bir kez gösterilen etkileşimli karşılama kartı.

<p align="center">
  <img src="docs/screenshots/05-about-updates.png" alt="BS: New File Hakkında ve GitHub Güncelleme Sistemi" width="49%" />
  <img src="docs/screenshots/06-welcome-tour.png" alt="BS: New File İlk Açılış Karşılama Rehberi" width="47%" />
</p>

---

## 📦 Kurulum (.DMG)

1. [**Releases (Sürümler)**](https://github.com/BurakGeckin/BS-NewFile/releases/latest) sayfasından **`BS-NewFile-1.0.dmg`** dosyasını indirin.
2. İndirilen `.dmg` dosyasını çift tıklayarak açın ve **`BS New File`** simgesini **`Applications` (Uygulamalar)** klasörüne sürükleyin.
3. Uygulama ücretsiz ve açık kaynak olarak dağıtıldığı için ilk açılışta macOS *"Geliştirici doğrulanamadı"* uyarısı gösterirse **Terminal**'i açıp şu komutu bir kez çalıştırın:
   ```bash
   xattr -cr "/Applications/BS New File.app"
   ```
4. Uygulamayı başlatın ve **Finder** sekmesindeki **Eklenti Ayarlarını Aç…** düğmesiyle (*Sistem Ayarları → Genel → Giriş Öğeleri ve Genişletmeler → Finder*) **BS: New File** eklentisini etkinleştirin.

---

## ⚡ Özellikler

| Modül | Neler Sunar? |
| :--- | :--- |
| **Finder Sağ Tık & Araç Çubuğu** | Klasör içinde boş alana veya klasör simgesine sağ tıklayarak **Yeni Dosya ▸** menüsünden anında dosya oluşturma; bulut klasörleri (iCloud Drive vb.) için Finder araç çubuğu düğmesi |
| **Üst Menü Çubuğu Başlatıcısı** | macOS üst menü çubuğunda **Simge**, **Simge + BS** veya **BS+** rozet seçenekleri; tüm aktif şablonlara, pano kaydına, dil seçimine ve güncelleme kontrolüne tek tık erişim |
| **10 Hazır Şablon & Özel İçe Aktarma** | Hazır gömülü **Word (`.docx`)**, **Excel (`.xlsx`)**, **PDF (`.pdf`)** belgeleri + `.txt`, `.md`, `.json`, `.html`, `.py`, `.sh` (otomatik çalıştırma izinli), `.rtf` ve **20 MB'a kadar özel örnek dosya içe aktarma** |
| **6 Renk & Sağ Tık İkon Teması** | *Çok Renkli*, *Okyanus Mavisi*, *Zümrüt Yeşili*, *Gece Moru*, *Kehribar* ve *Buz Beyazı* paletleri; `@2x` Retina yüksek kontrastlı bitmap işleyici sayesinde koyu/açık Finder menülerinde net görünüm |
| **Panodan Dosyaya & Değişkenler** | Panodaki metni `.txt`, görseli `.png` formatında kaydetme; `{{date}}`, `{{time}}`, `{{year}}`, `{{user}}`, `{{uuid}}`, `{{filename}}` dinamik yer tutucularıyla otomatik tarih/ad doldurma |
| **Çift Dil & GitHub Güncelleyici** | Uygulamayı kapatmadan anlık **Türkçe / English** geçişi ve `GitHub Releases API` üzerinden yeni sürüm bildirimi |

---

## 🛡️ Güvenlik ve Gizlilik Sözü

* **%100 Yerel & Sıfır Veri Toplama:** Hiçbir analitik, telemetri veya kişisel kullanım verisi toplanmaz. Ağ erişimi yalnızca siz açıkça istediğinizde (veya otomatik güncelleme açıksa) resmi GitHub Releases sürüm bilgisini okumak için kullanılır.
* **Üzerine Yazma Koruması (`.withoutOverwriting`):** Hedef klasörde aynı isimde bir dosya varsa mevcut dosyanızın üzerine **kesinlikle yazılmaz**; güvenli şekilde farklı bir isim seçmeniz istenir.
* **İsteğe Bağlı Pano Okuma:** Panonuz arka planda asla dinlenmez; pano içeriği yalnızca siz *Kopyalanan Metni Kaydet* veya *Kopyalanan Görseli Kaydet* seçeneğine tıkladığınız anda okunur.
* **Şeffaf Çalışma & Kolay Sıfırlama:** Arka planda gizli servis kurmaz; *Hakkında → Varsayılan Ayarlara Dön* üzerinden tek tıkla tüm tercihler fabrika ayarlarına döndürülebilir.

---

## 🇬🇧 English

**BS: New File 1.0** is a free, open-source, 100% local macOS utility built natively in Swift, SwiftUI, AppKit, and `FIFinderSync` (**Universal Binary** for Apple Silicon & Intel Macs running macOS 13.0+).

### Key Highlights
* **Native Finder Right-Click, Toolbar & Top Menu Bar:** Right-click on empty space inside any watched folder (or on a folder icon) in Finder to create files immediately, or launch templates from the customizable macOS top Menu Bar icon (*Icon*, *Icon + BS*, or *BS+*).
* **10 Built-in Templates + Custom File Import:** Ships with valid blank **Word (`.docx`)**, **Excel (`.xlsx`)**, and **PDF (`.pdf`)** documents alongside `.txt`, `.md`, `.json`, `.html`, `.py`, `.sh` (with executable flag support), and `.rtf` — plus **Import Template File…** for any custom document up to 20 MB.
* **Appearance Modes & 6 High-Contrast Icon Themes:** Switch seamlessly between *System*, *Dark*, and *Light* modes and 6 color themes (*Multicolor, Ocean Blue, Emerald Green, Royal Purple, Amber, Frost White*) with `@2x` Retina menu icons.
* **Clipboard-to-File & Smart Placeholders:** Save copied text as `.txt` or clipboard images automatically converted to `.png`, and use dynamic tokens (`{{date}}`, `{{time}}`, `{{year}}`, `{{user}}`, `{{uuid}}`, `{{filename}}`) in default filenames and starter templates.
* **Instant Bilingual UI & GitHub Updater:** Zero-restart switching between **English** and **Türkçe**, with a built-in GitHub Releases update checker.

### Installation
1. Download **`BS-NewFile-1.0.dmg`** from [**Releases**](https://github.com/BurakGeckin/BS-NewFile/releases/latest) and drag **`BS New File.app`** into **`/Applications`**.
2. If macOS Gatekeeper warns on first launch of unsigned open-source builds, run once in Terminal:
   ```bash
   xattr -cr "/Applications/BS New File.app"
   ```
3. Enable **BS: New File** under **System Settings → General → Login Items & Extensions → Finder**.

---

## 🛠️ Kaynak Koddan Derleme / Build from Source

Gereksinimler: **macOS 13.0+** ve **Xcode 15+**.

```bash
git clone https://github.com/BurakGeckin/BS-NewFile.git
cd BS-NewFile

# Sadece .app paketi derlemek için (dist/BS New File.app):
chmod +x build-app.sh build-dmg.sh
./build-app.sh

# Dağıtıma hazır sürükle-bırak .dmg kurulum imajı üretmek için (dist/BS-NewFile-1.0.dmg):
./build-dmg.sh
```

Alternatif olarak kök dizindeki `BSNewFile.xcodeproj` dosyasını doğrudan **Xcode** ile açıp herhangi bir geliştirici takımı seçmeye gerek kalmadan (**Sign to Run Locally** hazır ayarlıdır) **`⌘R`** tuşlarıyla derleyip çalıştırabilirsiniz.

---

## 📬 Geliştirici & İletişim / Developer & Contact

* **Geliştirici / Brand:** Burak Software (*Burak Geçkin*)
* **GitHub:** [@BurakGeckin](https://github.com/BurakGeckin)
* **E-posta / Contact:** [iletisim.buraksoftware@proton.me](mailto:iletisim.buraksoftware@proton.me)
* **Lisans / License:** [MIT License](LICENSE) — Ücretsiz ve açık kaynak. Beğendiyseniz sağ üstten ⭐ **Star** vererek destek olabilirsiniz!
