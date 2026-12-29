# Política de Privacidad — Inspiración SUD

**Última actualización:** 13 de julio de 2026
**Aplicable desde:** v1.0.0

Este directorio contiene la política de privacidad de la aplicación **Inspiración SUD** que se publica en Google Play.

## Archivo

- `privacy-policy.html` — documento HTML responsive (modo claro/oscuro según el sistema) listo para servirse por HTTPS. Es el archivo que se enlaza desde la Aplicación en **Configuración → Política de privacidad** y el que se ingresa en el campo "URL de la política de privacidad" de Google Play Console.

## Despliegue

### Opción A — mismo servidor del contenido (recomendado)

El servidor que ya hospeda el catálogo (`https://trivialm.elnodo.cc/`) está detrás de Cloudflare sirviendo archivos estáticos. Subí `privacy-policy.html` al mismo directorio y quedará accesible en:

```
https://trivialm.elnodo.cc/privacy-policy.html
```

En nginx la ruta equivalente sería `/usr/share/nginx/html/privacy-policy.html`.

### Opción B — GitHub Pages / Netlify / Vercel (alternativa gratuita)

1. Hacé fork/clone del repo o copiá sólo este archivo a un repo público nuevo (`inspiracion-sud-privacy`).
2. Activá Pages en `main` / `root`.
3. La URL pública será del estilo `https://<usuario>.github.io/inspiracion-sud-privacy/privacy-policy.html`.

### Opción C — hosting genérico

Cualquier hosting que sirva HTML estático sobre HTTPS sirve (S3 + CloudFront, Firebase Hosting, etc.). La única condición que exige Google Play es que la URL sea **pública** y **HTTPS**.

## Verificación

Una vez desplegada, validá que:

- `curl -I https://TU-URL/privacy-policy.html` devuelva `HTTP/2 200` y `content-type: text/html`.
- El HTML se vea bien en móvil (probá abrir la URL desde el navegador del teléfono).
- El enlace está dentro de la página de la Aplicación en Play Console → "Política de privacidad".

## Resumen del contenido

El documento cubre los 14 puntos que típicamente revisa el equipo de Google Play:

1. Identidad del responsable
2. Datos recopilados (mínimos: caché local + AdMob Advertising ID)
3. Datos NO recopilados
4. Finalidad de uso
5. Sección específica de Google AdMob (tercero, tratamiento de datos, configuración de flags)
6. Permisos del dispositivo declarados
7. Terceros con los que se comparten datos
8. Privacidad de menores
9. Controles del usuario
10. Medidas de seguridad (HTTPS, sin credenciales locales)
11. Transferencias internacionales
12. Cambios a la política
13. Base legal
14. Datos de contacto

## Idioma

El documento está redactado en español neutro (apto para audiencia hispanoamericana). Si en algún momento se publica una versión en inglés para iOS TestFlight o para mercados anglosajones, se debe duplicar el archivo como `privacy-policy-en.html` y referenciar la URL en inglés desde el campo correspondiente en App Store Connect.
