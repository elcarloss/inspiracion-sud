# Formulario de Seguridad de Datos — Google Play Console

> Documento de referencia para responder el cuestionario **Data safety** de Google
> Play Console. Cada sección corresponde a una pregunta del formulario oficial y
> contiene la respuesta recomendada junto con la evidencia en el código.

**App:** Inspiración SUD
**Package ID:** `com.inspiracionsud.inspiracion_sud`
**Política de privacidad:** https://trivialm.elnodo.cc/privacy-policy.html

---

## Sección 1 — Recopilación y uso de datos

### ¿La app recopila o comparte alguno de los tipos de datos necesarios?

**Sí** — se recopilan datos del tipo *Device or other IDs* (Advertising ID de
Google) a través de Google AdMob. No se comparten datos propios del usuario
con terceros fuera de lo declarado por el SDK de AdMob.

### Datos recopilados

| Tipo de dato | Recopilado | Compartido | Obligatorio | Se puede solicitar eliminación |
|---|---|---|---|---|
| **Device or other IDs** (Advertising ID) | ✅ Sí | ✅ Sí (con Google, vía AdMob) | No (gestionado por el SDK) | El usuario puede restablecer el Advertising ID desde Configuración Android → Google → Anuncios |

### Datos NO recopilados

Para cualquiera de los siguientes, contestar **No**: Location, Personal info
(name, email, phone, address), Financial info, Health and fitness, Messages,
Photos and videos, Audio files, Files and docs, Calendar, Contacts, App
activity (in-app actions, search history), Web browsing, App info and
performance (crash logs, diagnostics), no aplica ninguno.

---

## Sección 2 — Cada tipo de dato recopilado

### Device or other IDs (Advertising ID)

- **¿Se recopila?** Sí
- **¿Se comparte?** Sí
- **¿Es obligatorio o opcional?** El SDK de AdMob lo recopila
  automáticamente al mostrar anuncios; el usuario puede restablecerlo o
  excluirse desde la configuración del dispositivo.
- **¿Se puede solicitar eliminación?** Sí (vía reset del Advertising ID del
  sistema; la app no almacena el ID de forma persistente).
- **Finalidad:** Mostrar anuncios personalizados (legitimate interest,
  consentimiento AdMob).
- **Procesamiento:** En el dispositivo y en servidores de Google AdMob.
- **Retención:** Según política de retención de Google AdMob (no retenido
  por esta app).
- **Bibliotecas SDK:** `google_mobile_ads: ^9.0.0`
  ([`AndroidManifest.xml:33`](../../android/app/src/main/AndroidManifest.xml))
- **Evidencia:** El único punto donde se accede a datos sensibles es la
  inicialización de AdMob en
  [`AdManager.initialize()`](../../lib/core/ads/ad_manager.dart:56). No hay
  código que envíe datos del usuario a un servidor propio.

---

## Sección 3 — Prácticas de seguridad

- ✅ Los datos se transfieren por **HTTPS** (endpoint:
  `https://trivialm.elnodo.cc/inspirations.json`,
  ver [`app_constants.dart:11`](../../lib/core/constants/app_constants.dart)).
- ✅ El usuario puede solicitar la eliminación de sus datos (favoritos
  almacenados en `SharedPreferences` local) desinstalando la app.
- ❌ La app **no** solicita nombre, email ni credenciales.
- ❌ La app **no** cifra datos sensibles del usuario (no aplica — no
  almacena datos personales).

---

## Sección 4 — Cumplimiento de políticas de Google Play

- ✅ La app declara el uso de AdMob en el manifiesto.
- ✅ El usuario puede optar por no recibir anuncios personalizados mediante
  el ajuste *Opt out of Ads Personalization* en Configuración Android →
  Google → Anuncios. AdMob respeta esta preferencia automáticamente.
- ✅ Política de privacidad accesible desde la app (Configuración →
  Política de privacidad) y declarada en Play Console.

---

## Preguntas frecuentes del revisor (preemptivas)

1. **¿Por qué la app muestra anuncios?**
   Para financiar el desarrollo y mantenimiento del servicio de inspiración
   diaria. No es un modelo de suscripción.

2. **¿La app recopila ubicación?**
   No. El `ACCESS_NETWORK_STATE` declarado en el manifiesto se usa
   únicamente para diagnóstico de conectividad, no para geolocalización.

3. **¿La app accede a fotos del usuario?**
   No. La única foto que accede la app es la del icono que el usuario
   decide compartir explícitamente mediante la función "Compartir". Las
   imágenes de inspiración se descargan desde un CDN público.

4. **¿Los datos se envían cifrados?**
   Sí, todo el tráfico HTTP va sobre TLS 1.2+ (HTTPS).
