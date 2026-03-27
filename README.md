# Sahadayız - Halı Saha Maç Organizasyon Platformu

**[➡️ Tanıtım Sitesini Ziyaret Et](https://aliosmanny.github.io/sahadayizsite/)**

Bu proje, futbolseverleri bir araya getirerek kolayca halı saha maçı organize etmelerini, mevcut maçlara katılmalarını ve turnuvalar düzenlemelerini sağlayan **Flutter** ile geliştirilmiş bir mobil uygulamadır.

## 🎯 Projenin Amacı ve Çözdüğü Problemler

**Problem:** Amatör futbolseverler için düzenli olarak maç yapmak çoğu zaman zordur. Maç organize etmek için gereken oyuncu sayısını toplamak, uygun bir saha ve saat bulmak, herkesle tek tek (telefon, WhatsApp vb. üzerinden) iletişim kurmak dağınık ve verimsiz bir süreçtir. Maç iptal olduğunda veya bir oyuncu eksildiğinde tüm organizasyon aksayabilir.

**Çözüm:** "Sahadayız" uygulaması, bu süreci dijitalleştirerek basitleştirmek ve merkezileştirmek amacıyla geliştirilmiştir. Uygulamanın temel amacı şunlardır:

- **Organizasyonel Yükü Azaltmak:** Oyuncuları, takımları ve sahaları tek bir platformda birleştirerek maç ayarlama sürecini otomatize eder. "Maça 1 kişi eksik" derdine son verir.
- **Topluluk Oluşturmak:** Futbol tutkunlarının birbirleriyle kolayca tanışmasını, arkadaş eklemesini ve sosyal bir çevre oluşturmasını sağlar.
- **Erişilebilirliği Artırmak:** Kullanıcıların kendi seviyelerine ve konumlarına uygun maçları kolayca bulup katılmalarına olanak tanır.
- **Rekabeti Teşvik Etmek:** Turnuva modülü ile daha rekabetçi ve planlı etkinlikler düzenleme imkanı sunarak amatör futbol heyecanını bir üst seviyeye taşır.

Kısacası **Sahadayız**, futbol oynamak için gereken tüm engelleri ortadan kaldırarak insanları daha fazla hareket etmeye ve sosyalleşmeye teşvik eden bir sosyal spor platformudur.

## ✨ Temel Özellikler

- **Kullanıcı Yönetimi:**
  - E-posta/şifre ile kayıt olma ve giriş yapma (Firebase Auth).
  - Kişiselleştirilebilir kullanıcı profilleri.
- **Maç Organizasyonu:**
  - Yeni bir maç oluşturma (tarih, saat, lokasyon ve oyuncu sayısı belirleme).
  - Herkese açık maçları listeleme ve katılma.
  - Maç davetiyeleri gönderme ve alma.
- **Turnuva Modülü:**
  - Eleme usulü veya lig formatında turnuvalar oluşturma.
  - Turnuva fikstürünü ve maç sonuçlarını takip etme.
- **Sosyal Etkileşim:**
  - Arkadaş ekleme ve arkadaş listesini yönetme.
  - Uygulama içi temel mesajlaşma.
  - Lobi ekranında maç veya turnuva öncesi bekleme ve sohbet.
- **Saha Yönetimi:**
  - Anlaşmalı halı sahaların detaylarını ve konumlarını görüntüleme.
- **Yönetici Paneli:**
  - Turnuvaları yönetme, finansal verileri izleme ve saha bilgilerini düzenleme.
  - Destek için yapay zeka tabanlı chatbot.
- **Modern Arayüz:**
  - Lottie ile zenginleştirilmiş akıcı animasyonlar (yükleme, bekleme vb.).
  - Açık ve koyu tema desteği.

## 🚀 Kullanılan Teknolojiler ve Paketler

- **Platform:** Flutter
- **Backend ve Veritabanı:**
  - **Firebase Auth:** Kullanıcı kimlik doğrulama.
  - **Cloud Firestore:** Maç, turnuva, kullanıcı verileri gibi temel verilerin saklanması.
  - **Firebase Storage:** Profil resimleri gibi dosyaların saklanması.
  - **Firebase Dynamic Links:** Davetiye bağlantıları oluşturma.
- **State Management:**
  - **Provider:** Uygulama genelinde state yönetimi.
- **UI & UX:**
  - **Lottie:** Akıcı ve zengin JSON tabanlı animasyonlar.
  - **Google Fonts:** Modern ve okunaklı fontlar.
  - **fl_chart:** Finansal veriler için grafikler (Yönetici Paneli).
  - **table_calendar:** Maç ve turnuva takvimi.
- **AI & Makine Öğrenmesi:**
  - **Google Generative AI:** Yönetici paneli için akıllı asistan/chatbot.
- **Diğer Yardımcı Paketler:**
  - **intl:** Tarih ve saat formatlaması.
  - **shared_preferences / flutter_secure_storage:** Cihazda veri saklama.
  - **share_plus:** Davetiye gibi içerikleri paylaşma.

## 📂 Proje Yapısı (Özet)

- `lib/`: Uygulamanın ana Dart kodlarını içerir.
  - `admin/`: Yöneticilere özel ekranları barındırır.
  - `theme/`: Uygulamanın tema ayarlarını içerir.
  - `login_screen.dart`, `register_screen.dart`: Kullanıcı giriş/kayıt ekranları.
  - `main_screen.dart`, `lobby.dart`: Ana gezinme ve bekleme ekranları.
  - `match.dart`, `create_match_dialog.dart`: Maçlarla ilgili ekranlar ve bileşenler.
  - `tournament_screen.dart`, `turnuva.dart`: Turnuvalarla ilgili ekranlar.
- `assets/`: Uygulamanın kullandığı resimler ve Lottie animasyon dosyalarını içerir.

## ⚙️ Kurulum ve Başlatma

1.  **Projeyi Klonlayın:**
    ```bash
    git clone <proje-repo-adresi>
    ```
2.  **Firebase CLI Kurulumu ve Yapılandırması:**
    - Bu projeyi kendi Firebase projenize bağlamak için `firebase.json` ve `google-services.json` (Android) / `GoogleService-Info.plist` (iOS) dosyalarını kendi projenizin bilgileriyle güncellemeniz gerekmektedir.
3.  **Paketleri Yükleyin:**
    ```bash
    flutter pub get
    ```
4.  **Uygulamayı Çalıştırın:**
    - Bağlı bir emülatör veya fiziksel cihazda uygulamayı başlatmak için:
    ```bash
    flutter run
    ```
