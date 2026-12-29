# Inspiración SUD

Aplicación móvil moderna y minimalista que muestra imágenes inspiradoras relacionadas con La Iglesia de Jesucristo de los Santos de los Últimos Días. Las imágenes se descargan desde un servidor web y se cachean localmente para ofrecer una experiencia fluida incluso en dispositivos de gama baja.

## Características principales

- 🏠 **Pantalla principal** con la imagen destacada del día
- 🖼️ **Galería con scroll infinito** usando `CachedNetworkImage`
- 🔍 **Vista en pantalla completa con zoom** (`photo_view`)
- 📤 **Compartir** imágenes y mensajes vía apps del dispositivo
- ❤️ **Sistema de favoritos** persistente con `SharedPreferences`
- 🔎 **Búsqueda** por título y categoría
- 🏷️ **8 categorías**: Fe, Esperanza, Jesucristo, Familia, Oración, Escrituras, Servicio y Templos
- 🌗 **Tema claro y oscuro** con Material 3
- 📊 **Firebase Analytics** + **Firebase Crashlytics**
- 💰 **Google AdMob** (banners en galería + intersticiales cada 8 imágenes, sin anuncios en la primera sesión)
- ⚙️ **Pantalla de configuración**: compartir app, política de privacidad y calificar
- 🏗️ **Clean Architecture**: separación presentación / dominio / datos
- 🌍 Soporte para **múltiples idiomas** (ES/EN) preparado para扩展

## Requisitos

- Flutter SDK `>= 3.19.0`
- Dart `>= 3.3.0`
- Android `minSdkVersion 21` (Android 5.0)
- iOS `>= 12.0`
- Cuenta de Firebase con proyecto configurado
- Cuenta de AdMob con unidades de anuncios configuradas

## Configuración inicial

### 1. Clonar e instalar dependencias

```bash
flutter pub get
```

### 2. Configurar Firebase

```bash
# Instalar FlutterFire CLI
dart pub global activate flutterfire_cli

# Generar la configuración de Firebase para Android e iOS
flutterfire configure --project=tu-proyecto-firebase
```

Esto generará los archivos `firebase_options.dart` y actualizará la configuración nativa. Después reemplaza en `lib/main.dart` la llamada a `Firebase.initializeApp()` por:

```dart
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

### 3. Configurar AdMob

Edita `lib/core/constants/app_constants.dart` y reemplaza los IDs de prueba:

```dart
static const String androidBannerAdUnitId = 'ca-app-pub-TU-ANDROID-BANNER/XXXXXXXXXX';
static const String iosBannerAdUnitId = 'ca-app-pub-TU-IOS-BANNER/XXXXXXXXXX';
static const String androidInterstitialAdUnitId = 'ca-app-pub-TU-ANDROID-INT/XXXXXXXXXX';
static const String iosInterstitialAdUnitId = 'ca-app-pub-TU-IOS-INT/XXXXXXXXXX';
```

Y en `android/app/src/main/AndroidManifest.xml` e `ios/Runner/Info.plist` actualiza el `APPLICATION_ID` de AdMob con tus IDs reales.

### 4. Apuntar al servidor de contenido

Edita `lib/core/constants/app_constants.dart`:

```dart
static const String defaultContentUrl = 'https://tu-servidor.com/inspirations.json';
```

El JSON debe tener la estructura definida en `assets/data/inspirations_sample.json` o como mínimo un array de elementos como:

```json
[
  {
    "id": "faith-001",
    "title": "Título",
    "message": "Mensaje inspirador",
    "category": "fe",
    "image": {
      "url": "https://cdn.example.com/normal/faith-001.webp"
    },
    "scriptureReference": "Juan 3:16",
    "publishedAt": "2025-01-01T00:00:00Z"
  }
]
```

Las imágenes deben servirse desde la carpeta `/normal/` del CDN. El campo `image.thumbnail` es opcional: si se omite, la app usa la misma `image.url` como miniatura en la galería.

IDs de categoría válidos: `fe`, `esperanza`, `jesucristo`, `familia`, `oracion`, `escrituras`, `servicio`, `templo`.

## Compilar y ejecutar

```bash
# Análisis estático
flutter analyze

# Ejecutar en debug
flutter run

# Compilar APK de release
flutter build apk --release

# Compilar IPA para iOS
flutter build ipa --release
```

## Estructura del proyecto

```
lib/
├── main.dart                 # Bootstrap, Firebase, AdMob, DI
├── app.dart                  # Widget raíz y providers globales
├── core/                     # Utilidades compartidas
│   ├── constants/            # Constantes de la app y categorías
│   ├── theme/                # Tema M3 + ThemeCubit
│   ├── network/              # Cliente HTTP
│   ├── storage/              # SharedPreferences wrapper
│   ├── ads/                  # AdManager (AdMob)
│   ├── analytics/            # AnalyticsService (Firebase)
│   ├── errors/               # Excepciones y Failures
│   ├── utils/                # ShareHelper
│   └── di/                   # GetIt (inyección de dependencias)
├── data/                     # Capa de datos
│   ├── datasources/
│   │   ├── remote/           # JSON remoto
│   │   └── local/            # Caché y favoritos
│   ├── models/               # DTOs (deserialización JSON)
│   └── repositories/         # Implementación del repositorio
├── domain/                   # Capa de dominio
│   ├── entities/             # Entidades puras
│   ├── repositories/         # Contratos abstractos
│   └── usecases/             # Casos de uso
└── presentation/             # Capa de presentación
    ├── blocs/                # GalleryBloc, FavoritesBloc, ThemeCubit
    ├── pages/                # Home, Gallery, Fullscreen, Search, Favorites, Settings
    └── widgets/              # Cards, chips, banner ads, placeholders
```

## Decisiones de arquitectura

- **Clean Architecture estricta**: la presentación solo conoce la capa de dominio. Los detalles de fuentes de datos están encapsulados en la capa `data`.
- **BLoC** para estado complejo (galería, favoritos) y **Cubit** para estado simple (tema, navegación).
- **GetIt** como service locator para inversión de dependencias.
- **Repository pattern** con caché en memoria + persistencia en `SharedPreferences`.
- **CachedNetworkImage** con `memCacheWidth` para reducir consumo de memoria.
- **Scroll infinito** basado en paginación lógica sobre la lista filtrada.
- **Frecuencia de intersticiales** centralizada en `AdManager` para ajustar fácilmente.

## Roadmap / preparación para扩展

El proyecto está estructurado para soportar:

- 🔔 **Notificaciones diarias**: añadir `flutter_local_notifications` y programar la imagen destacada del día.
- 🔄 **Sincronización automática**: implementar `WorkManager` / `BGAppRefreshTask` que llame a `fetchInspirations`.
- 🌐 **Múltiples idiomas**: añadir nuevos `app_*.arb` y regenerar con `flutter gen-l10n`.
- 📅 **Calendario de contenido**: extender el JSON con `featuredAt` y `[startDate, endDate]`.
- 🎬 **Video y audio**: extender `Inspiration` y crear `VideoPlayerPage`.

## Licencia

Material de inspiración con fines espirituales. Las imágenes deben proceder de fuentes con los derechos correspondientes.