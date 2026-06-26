---
name: reporte-marketing
description: Genera un reporte de marketing de El Club del Té con datos reales de Meta Ads, Google Analytics 4, Instagram, Facebook orgánico, YouTube y Search Console (vía Windsor.ai). Úsalo cuando pidan "el reporte", métricas, cómo van las campañas, el resumen semanal/mensual, o cómo viene el tráfico/las redes.
argument-hint: [periodo ej. last_7d | last_30d | this_month]
---

## Objetivo

Armar un reporte de marketing claro y accionable para **El Club del Té**
(elclubdelte.com) combinando publicidad, analítica web, redes orgánicas y SEO.

El periodo a analizar es: **$ARGUMENTS** (si está vacío, usa `last_7d` y
compáralo contra los 7 días previos).

## Fuentes conectadas (Windsor.ai)

Usa los tools `mcp__Windsor_ai__*`. Para cada conector: **primero**
`get_fields` para validar los nombres de campo, **después** `get_data`.

| Conector (slug)     | Cuenta                         | Para qué sirve                    |
|---------------------|--------------------------------|-----------------------------------|
| `facebook`          | El Club del Té (2024)          | Meta Ads: gasto, ROAS, conversiones |
| `googleanalytics4`  | elclubdelte.com                | Tráfico web, sesiones, conversiones |
| `instagram`         | El Club Del Té                 | Alcance, seguidores, engagement   |
| `facebook_organic`  | El Club del Té / V. Bisogno    | Alcance y engagement orgánico FB  |
| `youtube`           | info@elclubdelte.com           | Vistas, suscriptores, watch time  |
| `searchconsole`     | elclubdelte.com                | Clicks, impresiones, posición SEO |

> No hay Google Ads conectado. Si el usuario lo menciona, avísale que esa
> fuente no está vinculada todavía.

## Pasos

1. **Resuelve el periodo** a partir de `$ARGUMENTS` (usa `date_preset` como
   `last_7d`, `last_30d`, `this_month`, etc.). Calcula también el periodo
   anterior comparable para mostrar variación %.
2. **Publicidad (`facebook`)**: trae `spend`, `impressions`, `clicks`,
   `ctr`, `purchase` / conversiones y su valor, y `roas` por campaña.
   Identifica las 2-3 campañas con mejor y peor rendimiento.
3. **Web (`googleanalytics4`)**: trae sesiones, usuarios, fuente/medio,
   conversiones y revenue. Detecta de dónde viene el mejor tráfico.
4. **Redes orgánicas (`instagram`, `facebook_organic`, `youtube`)**:
   alcance, engagement y crecimiento de audiencia.
5. **SEO (`searchconsole`)**: clicks, impresiones, CTR y posición media;
   destaca las consultas/páginas que más subieron o bajaron.
6. **Calcula todo con código** (no estimes a ojo) y redondea de forma
   legible. Todas las cifras monetarias en la moneda que devuelva la fuente.

## Formato del reporte

Responde en español, conciso, con esta estructura:

```
# 📊 Reporte El Club del Té — [periodo]

## 🎯 Titulares (3-4 bullets)
Lo más importante: qué subió, qué bajó, qué necesita atención.

## 💰 Publicidad (Meta Ads)
Gasto · ROAS · conversiones · mejores y peores campañas (con variación % vs periodo anterior)

## 🌐 Tráfico web (GA4)
Sesiones · usuarios · principales fuentes · conversiones

## 📱 Redes orgánicas
Instagram / Facebook / YouTube: alcance, engagement, crecimiento

## 🔍 SEO (Search Console)
Clicks · impresiones · posición media · consultas destacadas

## ✅ Recomendaciones
2-4 acciones concretas y priorizadas.
```

## Reglas

- Si una fuente no devuelve datos para el periodo, indícalo en una línea y
  sigue con el resto; no abortes el reporte completo.
- Cuando una recomendación implique **pausar/activar una campaña o cambiar un
  presupuesto** en Meta Ads, ofrece ejecutarla con `list_actions` +
  `execute_action`, pero **solo tras confirmación explícita** del usuario.
- Sé honesto con las variaciones: si algo empeoró, dilo.
