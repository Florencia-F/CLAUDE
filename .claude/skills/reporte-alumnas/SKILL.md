---
name: reporte-alumnas
description: Reporte semanal de El Club del Té con las alumnas interesadas en comprar cursos y las que quedaron en "pensarlo", a partir de las reuniones transcriptas. Úsalo cuando pidan "el reporte de alumnas", "quiénes están interesadas", "quiénes quedaron pensándolo", el seguimiento de ventas de cursos, o el resumen semanal de interesadas.
argument-hint: [periodo ej. last_7d | this_week | "8 al 14 de junio" | todas]
---

## Objetivo

Generar un reporte claro y accionable para **El Club del Té** (elclubdelte.com)
con **quiénes son las alumnas/prospectas interesadas en comprar un curso** y
**quiénes quedaron en "pensarlo"**, a partir de las **reuniones transcriptas**
que sube la usuaria.

El foco son dos grupos:
- 🟢 **Interesadas en comprar** — mostraron intención clara de inscribirse/comprar.
- 🟡 **Quedaron en pensarlo** — mostraron interés pero no se decidieron; hay que
  hacerles seguimiento.

El periodo a analizar es: **$ARGUMENTS** (si está vacío, usa `last_7d`: las
reuniones de los últimos 7 días).

## De dónde salen los datos

La fuente son las **transcripciones de reuniones** con clientas/alumnas.
Búscalas en este orden y usá todas las que correspondan al periodo:

1. **Carpeta GRABACIONES de Google Drive** (fuente principal). Estructura:
   `Drive › AVATAR - REUNIONES ALUMNAS › GRABACIONES`, con **una subcarpeta por
   clienta** y adentro la grabación + la transcripción `.vtt`.
   - Folder ID de GRABACIONES: `1Q5EE3a02cv-LNc9hsyt6OAuobWYje_92`.
   - Listá las subcarpetas con `search_files` (`parentId = '1Q5EE3a02cv-LNc9hsyt6OAuobWYje_92'`).
   - En cada subcarpeta, buscá el archivo de transcripción (extensión `.vtt` o
     título con `transcript`). Para leerlo: probá `read_file_content`; si falla
     por el tipo (`.vtt`), usá `download_file_content`. Si solo hay `.mp4`/`.m4a`
     y ningún texto, marcala `sin_transcripcion`.
   - Filtrá por `createdTime`/`modifiedTime` de la subcarpeta según el periodo.
   - Con muchas subcarpetas, procesalas **en paralelo** (un subagente por
     clienta) y después consolidá.
2. **Transcripciones pegadas o adjuntadas en la conversación** (cuando la usuaria
   te pasa una directamente en el chat).
3. **Carpeta `reuniones/` del repo** — archivos `.txt`, `.md`, `.vtt` o `.pdf`
   que la usuaria haya dejado ahí.

> **Nota importante sobre "Proyectos de claude.ai":** si la usuaria dice que
> subió transcripciones a un *Proyecto de Claude* (sección Proyectos de la app,
> ej. una carpeta "clientes"), esos archivos **no son accesibles** desde esta
> sesión (que solo ve el repo de GitHub y las apps conectadas: Drive, Gmail,
> Windsor). En ese caso, avisale y pedile que las deje en la carpeta GRABACIONES
> de Drive (o que las pegue en el chat) para poder leerlas.

> Si no encontrás ninguna transcripción para el periodo, **no inventes**:
> decíselo a la usuaria y pedile que suba las reuniones (o que confirme la
> carpeta), y ofrecé generar igual el reporte de seguimiento con lo que ya hay
> en el registro acumulado (las que quedaron pensándolo de semanas anteriores).

## Cómo clasificar a cada alumna

Por cada reunión, identificá a la **alumna/prospecta** (no al equipo del Club:
Victoria/Vicky, Martín, Santiago, Ivanna, Thais, etc. son del Club, no cuentan
como interesadas). Para cada una, determiná:

| Campo               | Qué poner                                                     |
|---------------------|--------------------------------------------------------------|
| `alumna`            | Nombre y apellido si está.                                    |
| `curso_interes`     | Qué curso/propuesta le interesa (Sommelier, Tea Blender, Anfitriona, etc.). |
| `estado`            | Uno de: `interesada`, `pensandolo`, `compro`, `no_interesa`, `sin_definir`. |
| `monto_estimado`    | Si se menciona precio/valor del curso. Si no, dejar vacío.    |
| `proximo_paso`      | Qué sigue (mandar info, llamar, esperar respuesta, etc.).     |
| `fecha_seguimiento` | Cuándo retomar, si se acordó algo.                            |
| `objeciones`        | Si quedó en pensarlo: por qué (precio, tiempo, dudas, etc.).  |
| `fecha_reunion`     | Fecha de la reunión.                                          |
| `fuente`            | Nombre del archivo / título de la transcripción.             |

**Criterios para el estado** (interpretá el sentido de la charla, no busques
palabras exactas):
- `interesada` → quiere avanzar: pide cómo pagar, pregunta fechas de inicio,
  dice "me anoto", "quiero hacerlo", acuerda inscribirse.
- `pensandolo` → le interesa pero no cierra: "lo voy a pensar", "lo consulto con
  mi marido", "ahora no puedo pero más adelante", "déjame ver el presupuesto".
- `compro` → ya se inscribió / pagó / es alumna confirmada de ese curso.
- `no_interesa` → descartó la propuesta.
- `sin_definir` → habló del Club pero no se puede determinar intención de compra
  (ej. entrevistas de feedback de alumnas que ya cursaron, reuniones internas).

> Ojo: muchas transcripciones pueden ser **entrevistas de feedback** a alumnas
> que ya hicieron cursos (no ventas). Esas van como `sin_definir` salvo que
> surja interés concreto por **otro** curso nuevo; en ese caso, registrá ese
> nuevo interés.

## Registro acumulado (memoria semana a semana)

Mantené el archivo **`alumnas/registro.csv`** como fuente de verdad acumulada,
para poder seguir a las que quedaron pensándolo a lo largo de las semanas.

Columnas:
`fecha_reunion,alumna,curso_interes,estado,monto_estimado,proximo_paso,fecha_seguimiento,objeciones,fuente,ultima_actualizacion`

Reglas de actualización (hacelo **con código**, leyendo y reescribiendo el CSV):
- **Upsert por (`alumna` + `curso_interes`)**: si la alumna ya estaba para ese
  curso, **actualizá** su fila (nuevo estado, próximo paso, fecha) en vez de
  duplicar. Si es nueva, agregá fila.
- Registrá la transición de estado (ej. quien estaba `pensandolo` y ahora
  `compro`) — eso es info valiosa para el reporte ("se cerraron N esta semana").
- `ultima_actualizacion` = fecha de hoy (usá la fecha del entorno).
- No borres filas históricas; el estado refleja lo último que se sabe.

## Pasos

1. **Resolvé el periodo** desde `$ARGUMENTS`. Si está vacío, `last_7d`. Aceptá
   también rangos en español ("del 8 al 14 de junio") o `todas`.
2. **Reuní las transcripciones** del periodo (ver "De dónde salen los datos").
3. **Extraé y clasificá** cada alumna según la tabla de arriba.
4. **Actualizá `alumnas/registro.csv`** (upsert). Creálo con encabezado si no
   existe.
5. **Calculá los números con código** (no estimes a ojo): cuántas interesadas,
   cuántas pensándolo, cuántas se cerraron, monto potencial en juego.
6. **Armá el reporte** con el formato de abajo.

## Formato del reporte

Respondé en español, concreto y accionable:

```
# 🎓 Reporte de Alumnas — El Club del Té · [periodo]

## 📌 Resumen
- 🟢 Interesadas en comprar: N
- 🟡 Quedaron en pensarlo: N
- ✅ Se cerraron esta semana: N
- 💰 Monto potencial en juego: $X (suma de montos estimados de interesadas + pensándolo)

## 🟢 Interesadas en comprar (N)
Por cada una: **Nombre** — curso · próximo paso · (monto si hay)

## 🟡 Quedaron en pensarlo (N)
Por cada una: **Nombre** — curso · objeción/motivo · cuándo retomar
> Estas son las prioritarias para seguimiento esta semana.

## 🔄 Movimientos vs. registro anterior
- Quién pasó de "pensándolo" a "comprado", quién sigue pendiente hace varias semanas, etc.

## ✅ Acciones sugeridas
2-4 acciones concretas y priorizadas (a quién contactar primero y con qué mensaje).
```

## Reglas

- **No inventes alumnas ni intenciones**: si no está claro en la transcripción,
  usá `sin_definir` y aclaralo. Es mejor decir "no pude determinarlo" que
  inflar los números.
- No cuentes al equipo del Club como interesadas.
- Si una transcripción está incompleta o cortada, indicalo y seguí con el resto.
- Cuidá los datos: el registro vive en el repo; no lo compartas afuera salvo que
  la usuaria lo pida.
- Las alumnas que quedaron en "pensarlo" son el activo más importante del
  reporte: siempre dejá clarísimo a quién hay que seguir y cuándo.
