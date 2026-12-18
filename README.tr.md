# App Architecture: Flutter Clean Architecture Şablonu

[🇬🇧 English](README.md)

Bu proje, yeni bir Flutter uygulamasına başlamak için hazırlanmış bir şablondur. Klasör yapısı, katmanlar ve temel altyapı hazırdır. Ayrıca tüm katmanlardan geçen, çalışır durumda bir örnek akış içerir. Yeni projende doğrudan kendi feature'larını geliştirmeye başlayabilirsin.

| Konu | Kullanılan |
|---|---|
| State yönetimi | Cubit (flutter_bloc) |
| Dependency injection | get_it |
| Navigasyon | auto_route |
| Network | Dio |
| Model ve state'ler | freezed |
| İkon, görsel ve fontlar | flutter_gen, flutter_svg (SVG'ler build sırasında derlenir) |
| Çoklu dil | gen-l10n (ARB dosyaları), intl |
| Lint | very_good_analysis |
| Cache | Hive (hive_ce) |
| Token saklama | flutter_secure_storage |
| Tema | Light ve dark mod, design token'lar |

Bu README, şablonun nasıl çalıştığını ve bu şekilde yapılandırılmasının nedenlerini açıklar. Kuralların tam listesi [`CLAUDE.md`](CLAUDE.md) dosyasındadır.

Şablonun arkasındaki kararları anlatan tanıtım yazısı: [Her Teknik Kararın Bir Nedeni Olmalı: Flutter Clean Architecture](https://ozlemkayaa.medium.com/her-teknik-karar%C4%B1n-bir-nedeni-olmal%C4%B1-flutter-clean-architecture-9e1722058833).

---

## İçindekiler

- [Kendi projende kullanmak](#kendi-projende-kullanmak)
- [Şablonu denemek](#şablonu-denemek)
- [Örnek ekranlar](#örnek-ekranlar)
- [Klasör yapısı](#klasör-yapısı)
- [Mimari nasıl işliyor](#mimari-nasıl-işliyor)
  - [Katmanlar neden ayrı](#katmanlar-neden-ayrı)
  - [Bir isteğin yolu: ekrandan sunucuya ve geri](#bir-isteğin-yolu-ekrandan-sunucuya-ve-geri)
  - [Modeller ve state'ler](#modeller-ve-stateler)
  - [Network ve hatalar](#network-ve-hatalar)
  - [Cache ve internetsiz çalışma](#cache-ve-internetsiz-çalışma)
  - [Oturum ve token](#oturum-ve-token)
  - [Ekranlar, navigasyon ve widget'lar](#ekranlar-navigasyon-ve-widgetlar)
  - [Tema](#tema)
  - [Çoklu dil](#çoklu-dil)
- [Ortam ayarları](#ortam-ayarları)
- [Kod üretimi](#kod-üretimi)
- [Analyzer kuralları](#analyzer-kuralları)
- [Testler](#testler)
- [Yeni feature eklemek](#yeni-feature-eklemek)

---

## Kendi projende kullanmak

Bu bölümde şablonu indirerek kendi uygulamana dönüştürme adımları açıklanır. Örneklerde uygulamanın adı `shop`, şirketin alan adı `sirketim.com` olarak geçiyor. Komutlarda bu değerler yerine kendi bilgilerini kullan.

### 1. Gerekenler

- Flutter kurulu olmalı. Şablon **Flutter 3.50.3** (Dart 3.14.3) ile yazıldı ve test edildi. Kendi sürümünü görmek için terminalde `flutter --version` komutunu çalıştır.
- Git kurulu olmalı.
- Test çalıştırıcısı [hottest](https://pub.dev/packages/hottest) kurulu olmalı; her makinede bir kez: `dart pub global activate hottest`.

### 2. Terminale yazılacak komutlar

Komutları aşağıdaki sırayla çalıştır:

```bash
# 1. Projelerini tuttuğun klasöre geç
cd ~/projeler

# 2. Şablonu indir
git clone https://github.com/ozlemkayyaa/flutter_clean_architecture_cubit.git

# 3. Kendi uygulamanı oluştur (shop ve com.sirketim yerine kendi bilgilerini yaz)
flutter create --org com.sirketim --platforms=ios,android shop

# 4. Şablon klasörüne geç ve paketleri indir
cd flutter_clean_architecture_cubit
flutter pub get

# 5. Şablonu kendi uygulamana uygula
dart run tool/apply_template.dart ../shop

# 6. Kendi uygulamanın klasörüne geç ve uygulamayı çalıştır
cd ../shop
flutter run --dart-define-from-file=config/development.json
```

İşlem tamamlandığında klasör yapısı şöyle görünür:

```
projeler/
├── flutter_clean_architecture_cubit/   # Şablon. Değiştirmen gerekmez, sonraki projelerde yine kullanırsın.
└── shop/                               # Senin uygulaman. Bundan sonra bu klasörde çalışırsın.
```

### 3. Komutlardaki adlar ne anlama geliyor?

| Komutta | Anlamı | Örnek |
|---|---|---|
| `shop` | Uygulamanın adı. Klasörün ve Dart paketinin adı olur. Yalnızca küçük harf, rakam ve alt çizgi kullan; boşluk ve Türkçe karakter kullanma. Ad rakamla başlayamaz. | `shop`, `my_shop` |
| `com.sirketim` | Alan adının ters çevrilmiş hâlidir. Uygulamanın kimliği bununla oluşur: `com.sirketim.shop`. App Store ve Google Play uygulamayı bu kimlikle tanır; yayınladıktan sonra değiştirirsen mağazada yeni bir uygulama sayılır. Alan adın yoksa `com.adsoyad` gibi bir şey yazabilirsin. | `com.sirketim` |
| `--platforms=ios,android` | Şablonun hazırladığı platformlar (izinler, yedekleme, diller). Başka bir platform (`macos`, `web`) sonradan `flutter create --platforms=<ad> .` ile eklenebilir ve kendi ayarlarını ister. | |
| `../shop` | Kendi uygulamanın klasörü. `..` bir üst klasör demektir. Şablon ve uygulaman yan yana durduğu için böyle yazılır. | `../my_shop` |

### 4. Araç ne yapar?

`dart run tool/apply_template.dart ../shop` komutu şunları yapar:

- Şablondaki kodu, testleri, asset'leri, ayar dosyalarını ve rehberleri (`docs/`) `shop` klasörüne kopyalar.
- Import'lardaki paket adını `shop` olarak değiştirir.
- Kök widget'ları uygulamanın adıyla adlandırır: `shop_app.dart` dosyası, `ShopApp` ve `ShopErrorApp` sınıfları.
- Gerekli paketleri, asset'leri, fontları ve çoklu dil ayarlarını `pubspec.yaml` dosyasına ekler; `flutter_lints` yerine `very_good_analysis` koyar.
- Android ayarlarını günceller (internet iznini ekler, otomatik yedeklemeyi kapatır) ve uygulamanın dillerini iOS `Info.plist` dosyasına yazar.
- Git ayarlarını yapar: `.gitattributes` dosyasını kopyalar ve şablonun kurallarını `.gitignore` dosyasına ekler. Böylece kişisel VS Code ayarları, `.env` dosyaları ve Claude'un kişisel dosyaları push edilmez.
- Kodu uygulamanın Dart sürümüne uyarlar; route, freezed, asset ve dil dosyalarını yeniden üretir.

Araç yalnızca yeni oluşturulmuş bir projede çalışır. `lib/` klasöründe `main.dart` dışında dosya varsa durur; böylece mevcut kodun üzerine yanlışlıkla yazılmasının önüne geçilir. Mevcut dosyaların üzerine yazmak istersen komutun sonuna `--force` ekle.

### 5. Uygulamana göre düzenlemen gerekenler

Aşağıdaki dosyalar kendi uygulamanın klasöründedir (`shop/`):

| Ne | Dosya | Yapılacak işlem |
|---|---|---|
| Uygulamanın içinde görünen ad | `lib/app/common/l10n/app_*.arb` | `appName` değerini her dilde değiştir. Bu ad splash ekranında ve Android'in son uygulamalar listesinde görünür. |
| Telefonda ikonun altındaki ad (Android) | `android/app/src/main/AndroidManifest.xml` | `android:label` değerini değiştir. |
| Telefonda ikonun altındaki ad (iOS) | `ios/Runner/Info.plist` | `CFBundleDisplayName` değerini değiştir. |
| API adresi | `config/development.json`, `config/production.json` | `API_BASE_URL` değerine kendi sunucunun adresini yaz. Şablonda `development.json` herkese açık demo servisi JSONPlaceholder'ı gösterir, `production.json` ise boş gelir (bkz. [Şablonu denemek](#şablonu-denemek)). Adres boş kaldığı sürece ana ekran "No server address is set yet" yazar. |
| Endpoint'ler | `lib/app/common/constants/network_paths.dart` | Kendi endpoint'lerini ekle. `examples` örnek akışa aittir ve demo servisin `/todos` adresini kullanır (bir sonraki adıma bak). |
| Renkler | `lib/app/common/constants/app_colors.dart`, `lib/app/common/theme/app_color_scheme.dart` | Paleti ve light/dark renk şemalarını kendi tasarımına göre değiştir. |
| Font | `assets/fonts/`, `pubspec.yaml` | Plus Jakarta Sans dosyalarını ve lisansını (`OFL.txt`; fontun lisansı bu dosyanın uygulamayla birlikte dağıtılmasını şart koşar, ayarlardaki lisanslar sayfası onu gösterir) değiştir, `fonts:` altındaki aileyi güncelle ve `./scripts/generate.sh` komutunu çalıştır. Tema font adını `FontFamily` üzerinden okur. |
| İkonlar ve logo | `assets/icons/`, `assets/images/` | Örnek SVG ikonları ve `app_logo.png` dosyasını (`2.0x/` ve `3.0x/` kopyalarıyla) kendi tasarımının dosyalarıyla değiştir, ardından `./scripts/generate.sh` komutunu çalıştır. |
| Metinler ve diller | `lib/app/common/l10n/` | `app_en.arb` ve diğer dillerdeki metinleri değiştir. Yeni bir dil için bütün anahtarlarıyla `app_<kod>.arb` ekle ve kodu `ios/Runner/Info.plist` içindeki `CFBundleLocalizations` listesine yaz. |
| Giriş ve token yenileme | `lib/app/common/get_it/service_locator.dart` | Backend'in token yenileme isteğini `refreshTokens` parametresine bağla. Adımlar `CLAUDE.md` dosyasındaki "Wiring a real backend's auth" bölümünde. |
| Zorunlu ve opsiyonel güncelleme | (yeni dosyalar) | İlk yayından önce, eski bir sürümü kapatabilmek için mağaza sürüm kontrolü ekle. Şablonda yok; adımlar `CLAUDE.md` dosyasındaki "Adding a store version gate" bölümünde. |

### 6. İlk feature'ın

Ana ekranda **Example** adında, baştan sona çalışan bir örnek akış var: bir model, bir remote ve bir local datasource, bir repository, home cubit'i ve her biri için bir test. Örnek veri içermez; listeyi development ortamında demo servisin `/todos` endpoint'inden ister. Başlangıçta herhangi bir dosyayı silmen gerekmez:

- Yeni bir ekran için Example dosyalarını kendi feature'ının adıyla kopyala ve aynı yapıyı koru. Adımlar [Yeni feature eklemek](#yeni-feature-eklemek) bölümünde.
- İlk gerçek listen ana ekranın yerini aldığında Example sınıflarını ve dosyalarını birlikte yeniden adlandır (örneğin `ExampleModel` → `ProductModel`, `NetworkPaths.examples` → `NetworkPaths.products`). Ardından `./scripts/generate.sh`, `flutter analyze` ve `hottest` komutlarını çalıştır. Şablonun başka hiçbir parçası Example adlarına bağlı değildir.

---

## Şablonu denemek

Şablonu değiştirmeden çalıştırmak için şablon klasöründe şu komutları çalıştır:

```bash
flutter pub get
flutter run --dart-define-from-file=config/development.json
hottest
```

Geliştirme ortamında `API_BASE_URL`, herkese açık bir demo servisi olan [JSONPlaceholder](https://jsonplaceholder.typicode.com) adresini kullanır. Bu servis bize ait değildir; yalnızca Example akışının (liste, yenileme, kaydırıp silme, çevrimdışı cache) gerçek bir ağ üzerinden nasıl çalıştığını göstermek için seçildi. Veriler sahtedir: silme isteği `200` döner ama sunucuda hiçbir şey silinmez, bu yüzden listeyi yenileyince silinen öğe geri gelir. Kendi backend'ini bağlarken adresi ve `NetworkPaths` değerlerini değiştir.

`production.json` bilerek boş bırakılmıştır; yayın derlemesi bu demo servise hiçbir zaman istek atmaz. Adres boşken ana ekran bir hata durumu gösterir: "No server address is set yet" yazısı ve bir yeniden dene butonu. Bu durumda internet üzerinden herhangi bir istek gönderilmez. Ayarlar ekranı sunucu olmadan da çalışır.

---

## Örnek ekranlar

Şablonda üç küçük ekran var. Her ekran, farklı bir yapıyı gösterir:

| Ekran | Ne gösteriyor |
|---|---|
| **splash** | Kısa bir giriş animasyonu oynarken kayıtlı oturumu yükler ve home'un liste isteğini arka planda gönderir, ardından ilk ekranı seçer. |
| **home** | Example akışı: API'den (development'ta demo servis JSONPlaceholder) çekilen ve cihazda saklanan bir liste. İnternet yoksa kayıtlı listeyi gösterir. Aşağı çekince yenilenir, kaydırınca onay alıp silinir. |
| **settings** | Tema ve dil seçimi (cihazda saklanır, uygulama yeniden açıldığında korunur) ve lisanslar sayfası. |

---

## Klasör yapısı

```
lib/
├── main.dart                 # Yalnızca main() fonksiyonu
├── core/                     # Projeden bağımsız altyapı
│   ├── auth/                 # Token saklama ve token ekleyen interceptor
│   ├── cache/                # Hive üzerinde çalışan cache
│   ├── network/              # Dio ile istek gönderme
│   ├── network_control/      # İnternet bağlantısını dinleme
│   ├── result/               # Result ve DataResult
│   ├── session/              # Oturum kapanınca verileri temizleme
│   ├── extensions/
│   └── logger/
└── app/                      # Uygulamaya özel kod
    ├── main_app.dart         # Kök widget
    ├── main_error_app.dart   # Uygulama açılamazsa gösterilen ekran
    ├── common/               # Tema, sabitler, metinler (l10n), ortak widget'lar, router, get_it
    └── features/
        ├── data/             # Model, datasource, repository
        └── presentation/     # Her ekran için cubit, view, view mixin ve widget'lar
```

`core/` klasöründeki modüller birbirini relative import ile kullanır, `app/` klasörüne bağlı değildir ve kod üretimi kullanmaz. Bu yüzden başka bir projeye olduğu gibi kopyalanabilir.

`main.dart` yalnızca uygulamayı başlatır. Açılış adımları `AppFunctions` içinde, widget ağacı kök widget'ta durur. Böylece bir açılış adımı başarısız olursa kullanıcı splash ekranında takılı kalmaz, bir hata ekranı görür.

---

## Mimari nasıl işliyor

### Katmanlar neden ayrı

```mermaid
flowchart TD
  View --> Cubit
  Cubit --> Repository
  Repository --> Remote["Remote datasource"]
  Repository --> Local["Local datasource"]
  Remote --> Dio
  Local --> Cache["Hive cache"]
```

Her katman yalnızca kendisinden bir alt katmanla iletişim kurar:

| Katman | Görevi |
|---|---|
| **View** | Ekranı çizer. Veriyi cubit'ten alır. |
| **Cubit** | Ekranın durumunu (state) tutar. Veriyi repository'den ister. |
| **Repository** | Verinin nereden geleceğine karar verir: internetten mi, cache'ten mi. |
| **Datasource** | İnternete ya da cihazdaki depoya erişir. |

Şablon Clean Architecture'ı pratik bir nedenle kullanır: her değişiklik türü tek bir yere düşmeli. Backend'de bir alanın adı değişirse yalnızca modelin güncellenmesi gerekir. Cache, Hive yerine başka bir depolama sistemine taşınırsa yalnızca tek bir dosya değiştirilir. Bir ekran yeniden tasarlandığında cubit ve alt katmanlar değişmeden kalır. Her katman somut bir sınıfa değil bir arayüze bağlı olduğu için de cubit; cihaz, sunucu veya veritabanı olmadan, sahte bir repository ile test edilebilir.

Katmanlar dosya sayısını artırır. Bu nedenle şablon, her feature'da katmanları olabildiğince yalın tutar. Repository her zaman vardır, çünkü cubit'in veriye açılan tek kapısıdır. Datasource ise yalnızca repository birden fazla kaynağı birleştiriyorsa eklenir: Example network'ü cache ile birleştirdiği için bir remote ve bir local datasource'a sahiptir; settings repository'si ise doğrudan cache ile konuşur.

Katmanları bir arada tutan kurallar `test/architecture/conventions_test.dart` dosyasındaki testlerle kontrol edilir: view datasource import etmez, data katmanı presentation katmanını import etmez, cubit arayüz işi yapmaz. Bir kural ihlal edildiğinde bunun kod incelemesinde fark edilmesini beklemek gerekmez; ilgili testler başarısız olur ve CI süreci de başarısızlıkla sonuçlanır. Bu testlerin nasıl yazıldığını ve sınırlarını anlatan yazı: [Flutter’da Mimari Kuralları Testlerle Korumak](https://ozlemkayaa.medium.com/flutterda-mimari-kurallar%C4%B1-testlerle-korumak-e235ecb4dfb4).

### Bir isteğin yolu: ekrandan sunucuya ve geri

Ana ekran, her feature için örnek niteliğindedir. Listenin baştan sona izlediği akış, her katmanın görevini ortaya koyar:

1. **View açılır ve ister.** `HomeView`, `HomeCubit`'i oluşturur ve `load()` metodunu çağırır. Cubit constructor'ında hiçbir iş yapmaz; böylece işin ne zaman başlayacağına ekran karar verir ve test, istek göndermeden bir cubit oluşturabilir.
2. **Cubit repository'ye sorar.** `HomeCubit`, cache'te liste varsa onu hemen gösterir (`getCachedExamples()`), yoksa yükleyiciyi (`isLoading`) açık tutar ve `ExampleRepository.getExamples()` metodunu çağırır. Her isteğe bir sıra numarası atanır (`_examplesRequest`); böylece geç gelen eski bir yanıt yeni veriyi ezemez. Her `await` sonrasında `isClosed` kontrol eder; ekran kapandıktan sonra gelen bir yanıt hataya yol açmak yerine yok sayılır.
3. **Repository sunucuya sorar.** `ExampleRemoteDatasource`'u çağırır; o da isteği `INetworkManager` üzerinden gönderir. Splash bu isteği zaten gönderdiyse (`prefetchExamples`) repository tekrar sormaz, o cevabı döner. Önce bağlantıyı kontrol etmez: bağlantı durumu internet çalışırken "yok" diyebilir, internet gerçekten yoksa da istek birkaç saniye içinde zaten başarısız olur.
4. **Network katmanı hata fırlatmadan cevap verir.** `DioNetworkManager`, `NetworkSuccess` veya `NetworkFailure` döner. Listedeki her eleman `ExampleModel.fromMap` ile okunur; bozuk eleman atlanır ve diğer elemanlar korunur.
5. **Repository cevabı bir sonuca çevirir.** Başarılı cevap cache'e yazılır ve `SuccessDataResult` olarak döner. Başarısız cevap, hata koduyla birlikte cache'teki listeyi de taşıyan bir `ErrorDataResult` olur; bu sayede ekran verileri göstermeye devam edebilir. Bu dönüşümü bütün repository'ler için `NetworkResultMapper` yapar.
6. **Cubit state'i yazar, view çizer.** Yükleniyor, boş, hata ve liste durumlarının her birinin kendi arayüzü vardır. Cubit hata kodunu (`AppErrorCode`) tutar, view onun metnini gösterir (`error.message(context.l10n)`); backend'in mesajı asla gösterilmez. Hatayla birlikte cache'teki veri de geldiyse liste ekranda kalır ve "kayıtlı veri gösteriliyor" notu çıkar.

Kullanıcı işlemi de aynı yolu izler, tek bir farkla. Kaydırarak silmeyi view mixin (`HomeViewMixin.confirmDelete`) yönetir: isteği `BlockingLoaderCubit.run` ile çalıştırır ve istek bitene kadar ekranı kilitler. `HomeCubit.deleteExample` başarıda `null`, hatada hata kodunu döner; mixin bu kodun metnini snackbar'da gösterir. Böylece cubit arayüze hiç dokunmaz ve ekran olmadan test edilebilir.

### Modeller ve state'ler

Modeller (`ExampleModel`, `SettingsModel`) ve bütün cubit state'leri [freezed](https://pub.dev/packages/freezed) sınıflarıdır. Bir model ya da state `==`, `hashCode`, `copyWith` ve `toString` ister; bunlar elle yazıldığında iki şekilde sessizce bozulur. `props` içine eklenmeyi unutulan bir alan, iki farklı state'i eşit gösterir; `emit` yeni state'i yok sayar ve ekran güncellenmez. Elle yazılmış bir `copyWith(error: null)` ise "bunu null yap" ile "eski değeri koru" arasındaki farkı anlayamaz; bir hatayı temizlemek için ek bir çözüm gerekir. freezed bu üyeleri alan listesinden üretir; böylece alan listesiyle üretilen üyeler arasında uyumsuzluk oluşmaz: `copyWith(error: null)` alanı gerçekten temizler, state içindeki listeler de yerinde değiştirilemez.

freezed yalnızca bu üyeler için kullanılır. Veri okuma elle yazılmaya devam eder: `fromMap` her alanı `ApiValue` üzerinden okur; bu sınıf bir sayı için hem `12`'yi hem `"12"`'yi kabul eder, okuyamadığı değeri `null` bırakır. Üretilen bir `fromJson` (json_serializable) ise backend'den gelen ilk beklenmedik değerde hata fırlatır ve bütün listeyi bir hata ekranına çevirir; bu yüzden şablon onu kullanmaz.

`core/` freezed kullanmaz. İçindeki birkaç değer tipi (`TokenPair`, `NetworkErrorModel`, `CacheKey`) Equatable ile elle yazılmıştır; böylece klasör, build adımı gerektirmeden her projeye kopyalanabilir.

### Network ve hatalar

- İstekler `INetworkManager` üzerinden gönderilir. Sonuç, başarılı (`NetworkSuccess`) veya başarısız (`NetworkFailure`) olarak döner; hata fırlatılmaz. Böylece unutulan bir `try/catch` bir ekranı çökertemez.
- Listeler eleman eleman okunur. Bozuk bir eleman atlanır, listenin geri kalanı gösterilir.
- Sunucudan gelen değerler `ApiValue` ile esnek okunur. Örneğin `12` ve `"12"` aynı sayı kabul edilir.
- Yalnızca GET ve HEAD istekleri yeniden denenir. Yeniden deneme yalnızca geçici hatalarda yapılır: bağlantı hatası, 502, 503 ve 504. Bir POST isteğini yeniden denemek aynı siparişi iki kez oluşturabilir; zaman aşımını yeniden denemek de beklemeye bir zaman aşımı süresi daha ekler.
- Backend'den gelen mesaj kullanıcıya gösterilmez. O mesaj teknik olabilir, başka bir dilde olabilir ya da sunucu hakkında bilgi verebilir. Uygulama hata koduna karşılık gelen kendi metnini gösterir (`AppErrorCode` → ARB dosyalarındaki metni); böylece kullanıcının gördüğü bütün metinler her dilde tek bir yerde durur.
- `API_BASE_URL` boşsa `DioNetworkManager` isteği göndermeden durur ve `NetworkErrorCodes.noBaseUrl` döner. Kullanıcı belirsiz bir hata yerine "No server address is set yet" yazısını görür.

### Cache ve internetsiz çalışma

- Cache, bakımı süren `hive_ce` paketiyle Hive üzerinde çalışır. Buradaki görevi küçüktür: listeleri ve ayarları cihazda bir anahtar altında saklamak. Uygulama Hive'ı doğrudan kullanmaz, `ICacheManager` üzerinden erişir. Hive'ı yalnızca tek bir dosya import eder; Hive'ı değiştirmek o dosyayı değiştirmek demektir.
- Modeller kendi `toMap` ve `fromMap` metotlarıyla düz `Map` olarak saklanır. Hive adapter'ı, tip numarası veya ek kod üretimi gerekmez. Modele artık uymayan kayıtlı bir veri, uygulamayı çökertmek yerine `null` olarak okunur.
- `ExampleRepository` her başarılı cevabı cache'e yazar. Ekran cache'teki listeyle hemen açılır ve cevap gelince onu yenisiyle değiştirir; böylece kimse elindeki veriyi görmek için yavaş bir bağlantıyı beklemez. İnternet yoksa ya da istek başarısız olursa cache'teki liste ekranda kalır ve "kayıtlı veri gösteriliyor" notu çıkar.
- İnternet geri gelince liste kendiliğinden yenilenir. İnternet yokken ekranın üstünde bir uyarı (`MaterialBanner`) gösterilir.
- Token'lar asla Hive'da tutulmaz; bir sonraki bölüme bak.

### Oturum ve token

Şablonda giriş ekranı yoktur, ancak giriş için gereken altyapı hazırdır:

- Token'lar yalnızca Keychain'de (iOS) ve Keystore'da (Android) saklanır (`SecureTokenStorage`). Hive cihazdaki düz bir dosyadır; bu yüzden token tutmaz. Kayıt bozuksa silinir ve kullanıcı çıkış yapmış sayılır; Keychain'in kendisi okunamazsa (cihaz henüz kilitliyse) hiçbir şey silinmez ve sonraki okuma yeniden dener.
- iOS'ta Keychain uygulamayla birlikte silinmez; yeniden kurulan uygulama eski oturumu bulurdu. Kurulumdan sonraki ilk açılışta `AuthRepository` bu oturumu siler: Hive uygulamayla birlikte silinir ve ona yazılan bir kurulum işareti ilk açılışı sonrakilerden ayırır.
- `AuthInterceptor` her isteğe token'ı ekler. Sunucu 401 dönerse token'ı yeniler ve isteği tekrar gönderir. Aynı anda birden fazla istek 401 alırsa yalnızca bir kez yenileme yapılır.
- Yenileme reddedilirse oturum kapanır. Yenileme sırasında internet hatası olursa oturum korunur: zayıf bir bağlantı kullanıcının oturumunu kapatmamalı.
- Kullanıcıya ait veri tutan sınıflar `Resettable` arayüzünü uygular. Oturum kapanınca `SessionManager` hepsini temizler. `ExampleRepository` de bunlardan biridir: cache'teki listesini siler, böylece sonraki kullanıcı bir önceki kullanıcının verisini asla görmez.

Gerçek bir backend'e bağlamak için gereken adımlar `CLAUDE.md` dosyasındaki "Wiring a real backend's auth" bölümündedir.

### Ekranlar, navigasyon ve widget'lar

- Uygulama boyunca yaşayan cubit'ler (ayarlar, bağlantı durumu) get_it'e singleton olarak kaydedilir ve kök widget'ta `BlocProvider.value` ile verilir. Bir ekrana ait cubit'ler (home, splash) factory olarak kaydedilir; ekran onları `BlocProvider(create:)` ile oluşturur ve ekranla birlikte kapanırlar. Bu ikisini karıştırmak sessizce sorun çıkarır: `BlocProvider(create:)` ile verilen bir singleton, ekranı kapanınca kapanır ve ekran bir sonraki açılışta hata verir.
- get_it bütün bağımlılıkları tek bir yerde (`ServiceLocator`) ve sabit bir sırayla tutar: önce datasource'lar, sonra repository'ler, sonra cubit'ler. Test, herhangi birini tek satırla sahtesiyle değiştirebilir.
- View'un `build` metodu ekrandaki parçaları yukarıdan aşağıya sırasıyla gösterir. Private widget sınıfı ve `_buildX()` metodu yoktur: anlamlı bir parça `widgets/` altında public bir widget olur; orada kolayca bulunur, tekrar kullanılır ve tek başına test edilir.
- Navigasyon, snackbar ve ekranı kilitleme gibi `BuildContext` gerektiren işler cubit'te değil, feature'ın view mixin'inde (`mixin/<feature>_view_mixin.dart`) yapılır.
- Yükleniyor, boş ve hata durumlarının her birinin kendi arayüzü vardır. Ortak widget'lar: `AppScaffold`, `AppLoader`, `AppEmptyState`, `AppIcon`, `AppSnackBar`.
- Navigasyon için auto_route kullanılır. Her ekran `@RoutePage()` ile işaretlenir ve `AppRouter` içine eklenir. Üretilen route sınıfları ekranın parametrelerini tipleriyle alır; eksik bir parametre uygulamanın çökmesine değil, derleme hatasına yol açar.
- Açılışta hangi ekranın gösterileceğine yalnızca splash karar verir. Oturum kapandığında yalnızca tek bir yer (`AppFunctions`) tepki verir: verileri temizler ve kullanıcıyı splash ekranına döndürür. Hiçbir ekran kendi başına giriş ekranına yönlendirmez.
- Kullanıcının başlattığı bir istek sürerken ekran kilitlenir, Android geri tuşu ve geri hareketi çalışmaz; böylece aynı işlem iki kez gönderilemez.

### Tema

- Renkler önce `AppColors` paletinde tanımlanır. Sonra `ColorScheme` ile görevlerine (primary, surface vb.) atanır.
- Material widget'ları `material_ui` paketinden gelir (`package:material_ui/material_ui.dart`). Flutter 3.50 `package:flutter/material.dart` import'unu kullanımdan kaldırdı; `flutter analyze` her kullanımını uyarı olarak gösterir.
- Widget'lar renkleri `context.colorScheme`, yazı stillerini `context.textTheme` üzerinden alır.
- Yazılar sistemin yazı boyutunu 1,3 kata kadar izler (`MainApp`); bu sınırı yükseltmeden önce her ekranı büyük boyutta kontrol et.
- İkon, görsel ve fontlara flutter_gen'in `assets/` klasörü ve `pubspec.yaml` dosyasından ürettiği sınıflarla erişilir (`Assets.icons.settings`, `Assets.images.appLogo`, `FontFamily.plusJakartaSans`). Böylece eksik ya da adı değişmiş bir dosya çalışma anında boş bir ikona değil, derleme hatasına yol açar. İkonlar SVG'dir ve `AppIcon` ile çizilir; `AppIcon` da `Icon` gibi boyutunu ve rengini `IconTheme` üzerinden alır. SVG'ler uygulama derlenirken ikili bir biçime çevrilir (`vector_graphics_compiler`); uygulama çizim sırasında SVG XML'i okumaz.
- Light ve dark tema aynı fonksiyonla üretilir; böylece ikisi arasında fark oluşamaz. Tek fark, kullanılan renk şemasıdır.
- Boşluk için `Gap(AppSizes.x)`, padding için `AppPadding`, köşe yuvarlaklığı için `AppRadius` kullanılır. Widget'larda doğrudan sayı veya renk kodu yazılmaz; bir tasarım değişikliği tek yerden yapılır.

### Çoklu dil

- Metinler ARB dosyalarındadır (`lib/app/common/l10n/app_en.arb`, `app_tr.arb`); Flutter'ın kendi üreticisi (gen-l10n) bunları `AppLocalizations` sınıfına çevirir. Widget'lar `context.l10n.homeTitle` okur; olmayan bir anahtar ekranda ham anahtar olarak değil, derleme hatası olarak çıkar.
- Değer alan bir metin tipli parametreli bir metoda dönüşür, sayı içeren bir metin her dilin kendi çoğul kurallarını kullanır. Çalışma anında dosya yüklenmez ve global bir durum tutulmaz; testler metinleri `lookupAppLocalizations(const Locale('en'))` ile alır, ek kurulum gerekmez.
- Uygulama, kullanıcı ayarlardan bir dil seçene kadar cihazın dilini kullanır; seçim tema gibi saklanır.
- `conventions_test.dart`, her dilin İngilizceyle aynı anahtar ve yer tutuculara sahip olduğunu ve her anahtarın kullanıldığını kontrol eder.

---

## Ortam ayarları

```bash
flutter run --dart-define-from-file=config/development.json
flutter run --dart-define-from-file=config/production.json
```

- Ayarlar `config/` klasöründeki JSON dosyalarındadır ve derleme sırasında uygulamaya eklenir. Uygulama açılırken ayrı bir kurulum adımı çalışmaz.
- Flag verilmezse `API_BASE_URL` boş kalır; demo servis yalnızca `config/development.json` ile gelir.
- Bu dosyalar repoya eklenir ve uygulama tarafından okunabilir. Bu yüzden içlerine API anahtarı gibi gizli bilgiler yazılmaz.

---

## Kod üretimi

Bu projede dört kod üreticisi çalışır: route sınıfları için auto_route, model ve state'ler için freezed, asset ve fontlar için flutter_gen, ARB dosyalarındaki metinler için gen-l10n.

```bash
./scripts/generate.sh            # bir kez üretir
./scripts/generate.sh --watch    # dosya kaydedildikçe yeniden üretir
```

- Bir view'un `@RoutePage()` işaretini, router'ı, bir modeli, bir state'i, `assets/` altındaki bir dosyayı veya bir ARB dosyasını değiştirdikten sonra çalıştır.
- Üretilen dosyalar (`app_router.gr.dart`, `*.freezed.dart` dosyaları ve asset, font ve dil sınıflarının bulunduğu `lib/app/common/gen/`) repoya eklenir. Böylece repo klonlandıktan sonra önce üretici çalıştırmadan derlenir, kod incelemesinde de neyin değiştiği görünür. CI bu dosyaları yeniden üretir; fark çıkarsa build başarısız olur.
- `build.yaml` her üreticiyi yalnızca okuması gereken dosyalarla sınırlar; proje büyüdükçe üretim yine hızlı kalır.
- flutter_gen'in bütün seçenekleri `pubspec.yaml` içinde değeri ve ne işe yaradığıyla yazılıdır (Lottie ve Rive desteği, görsel boyutları, adlandırma biçimi ve diğerleri); neyin açılabileceğini oradan görebilirsin.
- Üretilen dosyaları elle değiştirme. Kaynak dosyayı düzenleyip kodu yeniden üret.

---

## Analyzer kuralları

Kurallar yaklaşık 220 kuraldan oluşan sıkı bir set olan [very_good_analysis](https://pub.dev/packages/very_good_analysis) paketinden gelir ve `flutter analyze` hiçbir uyarı göstermemelidir; CI bunu her pull request'te ve `main`'e yapılan her push'ta çalıştırır. Bunlardan bazıları:

- **Sıkı tipler** (`strict-casts`, `strict-inference`, `strict-raw-types`). Bir Flutter uygulamasının çalışırken en sık hata verdiği yer JSON okumaktır: `dynamic` bir değerin sessizce `int` kabul edilmesi. Sıkı tiplerde her böyle dönüşüm açıkça yazılmak zorundadır; sunucudan gelen verinin `ApiValue` ile okunmasının nedeni de budur.
- **Gizlenen hatalar** (`unawaited_futures`, `only_throw_errors`, `avoid_dynamic_calls` ve diğerleri). Unutulan bir `await` ya da `dynamic` üzerinde çağrılan bir metot sorunsuz derlenir ve sonra, kullanıcının telefonunda hata verir.
- **Kaynaklar** (`cancel_subscriptions`, `close_sinks`). Açık bırakılan bir stream, kapanmış bir ekranın cubit'ini bellekte tutar.
- **Değişmezlik** (`prefer_final_*`, `prefer_const_*`). State'ler ve modeller yerinde değişmez; `const` widget'lar yeniden oluşturulmaz.
- **Okunabilirlik** (`prefer_single_quotes`, `directives_ordering` ve diğerleri). Her yerde tek bir stil olur; böylece bir diff yalnızca gerçek değişiklikleri gösterir.

- **Import'lar.** `lib/app/` package import kullanır; `lib/core/` başka bir projeye kopyalanabilsin diye relative import kullanır (`lib/core/analysis_options.yaml`).

`analysis_options.yaml` yalnızca bu şablonun farklı yaptığı kuralları kapatır ve her birinin yanında gerekçesi yazar; başka bir kuralı kapatmadan önce gerekçesini ekle. Hangi katmanın neyi import edebileceği gibi lint ile ifade edilemeyen kurallar `conventions_test.dart` dosyasındadır.

---

## Testler

```bash
hottest
```

- Testler `flutter test` yerine [hottest](https://pub.dev/packages/hottest) ile çalışır: yalnızca değişeni derler ve dosyaları sıcak worker'larda çalıştırır, bu yüzden her test dosyası değiştirdiği global durumu geri alır.
- Mock kütüphanesi kullanılmamaktadır. Sahte (fake) sınıflar elle yazılır, `test/support/` klasöründe durur ve bütün testler tarafından paylaşılır. Sahte sınıf gerçeği gibi davranır (sahte local datasource kaydedileni gerçekten tutar); böylece testler çağrı sırasını değil sonucu kontrol eder.
- Example akışının her katmanının kendi testi vardır: model okuma (`example_model_test.dart`), sahte datasource'larla repository (`example_repository_test.dart`) ve cubit (`home_cubit_test.dart`).
- Her cubit için şunlar test edilir: constructor'da istek atılmaması, başarılı ve başarısız yükleme, işlem hatasının döndürülmesi, geç gelen eski bir yanıtın yeni veriyi ezmemesi ve kapanmış bir cubit'in yanıtları yok sayması.
- `app_flow_test.dart`, gerçek kök widget ve router ile splash → home → settings akışını, silme işlemini ve dil değiştirmeyi test eder.
- Beklenen metinler `test/support/l10n.dart` dosyasından gelir, hiçbir zaman sabit bir metinden değil; böylece bir çeviriyi değiştirmek testi bozmaz.
- `conventions_test.dart` mimari kurallarını kontrol eder; modellerin ve state'lerin freezed sınıfı olması ve her dilde her anahtarın bulunması da bunlara dahildir.

---

## Yeni feature eklemek

Example akışındaki yapıyı temel al:

1. `data/models/` altında modeli freezed sınıfı olarak yaz: `fromMap` değerleri `ApiValue` ile okusun, `toMap` açıkça yazılsın (`example_model.dart` gibi).
2. `data/repositories/` altında repository'yi yaz. Birden fazla veri kaynağı birleşiyorsa datasource ekle.
3. `presentation/<feature>/` altında cubit'i (freezed state'iyle birlikte), view'u, view mixin'i ve widget'ları oluştur. View'u `@RoutePage()` ile işaretle. Metinlerini her ARB dosyasına ekle.
4. Sınıfları `ServiceLocator` içinde kaydet. Ekrana ait cubit için `registerFactory` kullan.
5. Route'u `AppRouter` içine ekle ve `./scripts/generate.sh` komutunu çalıştır.
6. Testleri yaz (model, repository, cubit) ve feature'ın sahte sınıflarını `test/support/` altına ekle. Ardından `flutter analyze` ve `hottest` komutlarını çalıştır.
