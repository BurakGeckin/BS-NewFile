# 🚀 BS: New File 1.0 — İlk Açık Kaynak Sürümü / Initial Open-Source Release

**BS: New File 1.0**, macOS Finder’da yıllardır eksik olan **Sağ Tık → Yeni Dosya** özelliğini, özelleştirilebilir **Üst Menü Çubuğu** başlatıcısı, 6 renk teması, hazır ofis/kod şablonları ve panodan dosyaya kaydetme özellikleriyle yerel (`Swift`, `SwiftUI`, `AppKit`, `FIFinderSync`) ve %100 açık kaynak olarak Mac’inize getirir.

---

## ✨ Öne Çıkan Özellikler (v1.0)

- 🖱️ **Finder Sağ Tık & Araç Çubuğu Eklentisi:** Herhangi bir klasörde boş alana veya doğrudan klasör simgesine sağ tıklayarak **Yeni Dosya ▸** menüsünden saniyeler içinde yeni dosya oluşturun.
- 🧭 **Üst Menü Çubuğu (Menu Bar) Başlatıcısı:** *Simge*, *Simge + BS* veya *BS+* rozet stilleriyle sağ üst menüden tek tıkla şablondan dosya üretin.
- 📄 **10 Hazır Ofis, Metin & Kod Şablonu + Özel Dosya İçe Aktarma:**
  - Gömülü hazır **Word (`.docx`)**, **Excel (`.xlsx`)** ve **PDF (`.pdf`)** belgeleri
  - **Metin (`.txt`)**, **Markdown (`.md`)**, **JSON (`.json`)**, **HTML (`.html`)**, **Python (`.py`)**, **Shell Betiği (`.sh`)**, **Zengin Metin (`.rtf`)**
  - **Dosyadan Şablon Ekle…** ile kendi örnek belgelerinizi (20 MB’a kadar) şablon olarak tanımlama
- 🎨 **Görünüm & 6 Sağ Tık Menü Teması:** *Sistem / Koyu / Açık* modları ve `@2x` Retina yüksek kontrastlı sağ tık menü ikon temaları (*Çok Renkli, Okyanus Mavisi, Zümrüt Yeşili, Gece Moru, Kehribar, Buz Beyazı*).
- 📋 **Panodan Doğrudan Dosyaya:** Kopyalanan metni `.txt`, kopyalanan görseli otomatik `.png` olarak kaydetme.
- 🪄 **Akıllı Değişkenler:** Dosya adlarında ve metin şablonlarında `{{date}}`, `{{time}}`, `{{year}}`, `{{user}}`, `{{uuid}}`, `{{filename}}` desteği.
- 🌐 **Tam Türkçe & İngilizce Desteği:** Yeniden başlatma gerektirmeyen anlık `TR / EN` dil geçişi.
- 🛡️ **%100 Yerel & Güvenli:** Sıfır telemetri/analitik, mevcut dosyaların üzerine yazmama koruması ve isteğe bağlı pano okuma.

---

## 📦 Kurulum / Installation

1. Aşağıdaki **Assets** bölümünden **`BS-NewFile-1.0.dmg`** dosyasını indirin ve **`BS New File.app`** uygulamasını **`Applications` (Uygulamalar)** klasörüne sürükleyin.
2. Uygulama ücretsiz ve açık kaynak olarak dağıtıldığı için ilk açılışta macOS *"Geliştirici doğrulanamadı"* uyarısı gösterirse **Terminal**'de bir kez şu komutu çalıştırın:
   ```bash
   xattr -cr "/Applications/BS New File.app"
   ```
3. Uygulamayı açıp **Sistem Ayarları → Genel → Giriş Öğeleri ve Genişletmeler → Finder** altından **BS: New File** eklentisini etkinleştirin.

---

## 🇬🇧 English Summary

**BS: New File 1.0** is a free, 100% local, open-source macOS utility built natively with SwiftUI and `FIFinderSync` (Universal Binary for Apple Silicon & Intel Macs on macOS 13.0+). It adds a customizable **Right-Click → New File** context menu to Finder alongside a top Menu Bar launcher, shipping with built-in `.docx`, `.xlsx`, `.pdf`, `.txt`, `.md`, `.json`, `.html`, `.py`, `.sh`, and `.rtf` templates, custom template file import, clipboard-to-file (`TXT` / `PNG`) saving, dynamic `{{date}}` placeholders, 6 high-contrast icon themes, and instant English/Turkish switching.
