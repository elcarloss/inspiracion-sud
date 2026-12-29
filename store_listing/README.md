# Checklist de subida a Google Play — Inspiración SUD

> Todos los archivos necesarios para publicar la app en Google Play Console
> ya están generados en este directorio y en `../`. Esta guía explica qué
> archivo va dónde y en qué orden completar el formulario.

## 1. Estructura de archivos generados

```
inspiracion_sud/
├── store_listing/
│   ├── README.md                 ← este archivo
│   ├── data_safety.md            ← respuestas para el cuestionario Data safety
│   ├── graphics/
│   │   ├── icon-512.png          ← icono 512×512 para Play Console (App icon)
│   │   └── feature-graphic.png   ← 1024×500 feature graphic
│   ├── es/
│   │   ├── title.txt             ← título (16/50 chars)
│   │   ├── short_description.txt ← descripción corta (80/80 chars)
│   │   ├── full_description.txt  ← descripción larga (1918/4000 chars)
│   │   └── release_notes.txt     ← notas de versión (396/500 chars)
│   └── en/
│       ├── title.txt
│       ├── short_description.txt
│       ├── full_description.txt
│       └── release_notes.txt
└── build/app/outputs/bundle/release/
    └── app-release.aab           ← (por generar — ver paso 2)
```

## 2. Generar el Android App Bundle (.aab)

Google Play **requiere** formato `.aab` desde agosto 2021 (no se puede subir
un APK directo para publicación). El APK release que ya generaste sirve para
distribución directa o testing, pero **no** para Play Store.

```bash
cd /home/calarcon/projects/inspiracion_sud
flutter build appbundle --release
# Salida: build/app/outputs/bundle/release/app-release.aab
```

Esto firma con la upload key configurada en `android/key.properties`
(`alias=upload`, `password=Carlitos05&`). Vas a necesitar esa misma clave
para actualizaciones futuras — **guardala en un lugar seguro**.

## 3. Subida paso a paso en Play Console

### 3.1 Crear la app

1. https://play.google.com/console → **Create app**
2. Nombre: *Inspiración SUD* (de `store_listing/es/title.txt`)
3. Idioma predeterminado: **Spanish (Spain)** o **Spanish (United States)**
4. App o juego: **App**
5. Gratuita o de pago: **Gratuita**

### 3.2 Ficha de Play Store (Store listing)

**App details → Main store listing → Spanish (United States)**

| Campo | Valor | Fuente |
|---|---|---|
| App name | Inspiración SUD | `es/title.txt` |
| Short description | (texto corto) | `es/short_description.txt` |
| Full description | (texto largo) | `es/full_description.txt` |
| App icon | `graphics/icon-512.png` | — |
| Feature graphic | `graphics/feature-graphic.png` | — |
| Screenshots | ⚠️ **generar manualmente** — ver §3.3 | — |

Repetir para **English (United States)** cargando los archivos de `en/`.

### 3.3 Screenshots — ⚠️ acción manual requerida

Los screenshots **no se pueden generar automáticamente** porque requieren
capturar la app corriendo en un dispositivo/emulador con contenido real.

**Requisitos mínimos:**
- **Phone:** ≥ 2 capturas, relación 16:9 o 9:16, entre 320 px y 3840 px
- **7-inch tablet** (opcional): ≥ 1 captura
- **10-inch tablet** (opcional): ≥ 1 captura

**Cómo generarlos rápido:**
```bash
# 1) Levantar emulador
emulator -avd Pixel_7_API_34
# 2) Instalar el APK debug (con test ads visibles)
flutter run --debug
# 3) Capturar pantallas representativas: Home, Gallery, Fullscreen, Favorites
adb shell screencap -p /sdcard/home.png
adb pull /sdcard/home.png store_listing/graphics/screenshot-phone-1-home.png
# Repetir para cada pantalla
```

Subí al menos 4 capturas: Home, Galería, Favoritos, Vista pantalla
completa. Play Console las recorta automáticamente.

### 3.4 Release → Production

1. **Release → Create release → Production**
2. **App signing by Google Play** — usar la opción recomendada (deja que
   Google maneje la app signing key). Vas a tener que subir el archivo
   **PEP (Play Encrypt Private Key)** o seguir el flujo "Export and
   upload" desde Android Studio si tu keystore es nuevo.
3. **App bundles**: *Upload* → seleccionar
   `build/app/outputs/bundle/release/app-release.aab`.
4. **Release name**: `1.0.0`
5. **Release notes**: pegar el contenido de `es/release_notes.txt`.

### 3.5 Data safety

Ir a **Policy → Data safety → Start**. Usar
[`data_safety.md`](./data_safety.md) como guía. Resumen de respuestas:

| Pregunta | Respuesta |
|---|---|
| ¿Recopila datos? | **Sí** (Device or other IDs vía AdMob) |
| ¿Comparte datos? | **Sí** (con Google, vía AdMob) |
| Location / Personal / Financial / Health / Messages / Photos / Audio / Files / Calendar / Contacts / App activity / Web browsing / App info | **No** a todos |
| ¿El usuario puede solicitar eliminación? | **Sí** (reset Advertising ID + uninstall) |
| ¿Datos cifrados en tránsito? | **Sí** (HTTPS) |

### 3.6 Content rating

1. **Policy → App content → Content rating → Start questionnaire**
2. Categoría: **App de utilidad / Lifestyle** (cualquiera aplica)
3. **Violencia:** No
4. **Contenido sexual:** No
5. **Lenguaje:** No
6. **Drogas:** No
7. Completar → te da una clasificación PEGI / ESRB (suele ser **PEGI 3**
   y **Everyone**).

### 3.7 Target audience & content

1. **Policy → App content → Target audience**
2. Edad objetivo: **All ages** (la app es apta para todo público)

### 3.8 App content (resto)

- **Ads:** la app contiene anuncios → marcar **Sí, nuestra app contiene
  anuncios**. Tipo: **Anuncios (AdMob)**.
- **Store listing experiments / Pricing / Distribution:** dejar valores
  predeterminados (gratis, disponible en todos los países).

### 3.9 Pricing & distribution

- App gratuita.
- Países: seleccionar todos o al menos: México, Estados Unidos, España,
  Argentina, Chile, Colombia, Perú.
- Marketing opt-out: dejar como está.

### 3.10 Enviar para revisión

**Release → Production → Review release → Start rollout to Production**.
La revisión inicial suele tardar entre 24 h y 7 días.

## 4. Después de aprobar

1. **Importante:** guardá el archivo `app-release.aab` y la **upload key**
   en un lugar seguro (gestor de contraseñas tipo Bitwarden / 1Password).
   Si perdés la upload key no vas a poder subir actualizaciones.

2. **Dashboard → Setup → App signing** — descargá el **app signing
   certificate** que Google genera y guardalo como respaldo.

3. La próxima vez que subas una versión, solo necesitás rebuildar el AAB
   y repetir §3.4 con el nuevo `versionCode` (incrementar
   `pubspec.yaml:4` `version: 1.0.0+1` → `1.0.1+2`).

## 5. Notas sobre la versión iOS

Esta guía es solo para Google Play (Android). Si en algún momento querés
publicar en App Store:

1. Configurar los `iosBannerAdUnitId` / `iosInterstitialAdUnitId` reales
   en `lib/core/constants/app_constants.dart:31-33` (ahora mismo son los
   IDs TEST de Google — bug pendiente).
2. Generar assets iOS en Xcode con AppIcon.appiconset (la imagen
   `assets/icon/icon.png` ya queda referenciada por
   `flutter_launcher_icons` si se cambia `ios: true` en `pubspec.yaml`).
3. `flutter build ipa --release` y subir a App Store Connect.
