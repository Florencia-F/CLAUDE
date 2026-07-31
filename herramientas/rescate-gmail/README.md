# Rescate de casilla Gmail antes de borrar una cuenta

Herramientas para salvar el correo de una cuenta de Google Workspace que se va a
eliminar, sin acceso a la consola de administración.

**Caso para el que se armó:** rescatar `florencia.patruno@elclubdelte.com`
(6 años de correo) antes de dar de baja la cuenta. Plan Business Standard y
Starter, macOS, sin permisos de administrador del dominio.

---

## Lo primero: la advertencia importante

Al eliminar un usuario, la consola de administración ofrece "transferir datos a
otro usuario". **Ese traspaso cubre Drive y Calendar, pero NO Gmail.** Si la
cuenta se borra sin hacer una copia aparte, el correo se pierde y no se
recupera.

En Business Standard tampoco existen Google Vault ni las licencias de usuario
archivado — esas dos alternativas arrancan en Business Plus. Por eso todo lo que
sigue se hace desde adentro de la cuenta que se va a borrar.

## Requisito que bloquea todo lo demás

Hay que poder **iniciar sesión como la cuenta de origen**: contraseña y segundo
factor. Sin eso no hay ninguna vía posible sin administrador. Si no tenés el
acceso, conseguilo antes de seguir.

---

## Preparación (una sola vez)

### 1. Instalar las herramientas

```bash
brew install imapsync isync
```

`imapsync` copia de una casilla a otra. `isync` (el comando se llama `mbsync`)
baja una copia local a la Mac. Según qué ruta elijas vas a usar una u otra.

### 2. Activar IMAP en la cuenta de origen

Entrá a Gmail como `florencia.patruno@` → *Configuración* → *Reenvío y correo
POP/IMAP* → **Habilitar IMAP** → Guardar.

### 3. Generar contraseñas de aplicación

En `myaccount.google.com/apppasswords`, con la cuenta de origen. Requiere tener
la verificación en dos pasos activada; si no lo está, activala primero.

Repetí el paso con la cuenta de destino si vas a copiar a `info@`.

> **Si la opción de contraseñas de aplicación no aparece**, el administrador del
> dominio las tiene deshabilitadas. En ese caso saltá a la Ruta B con
> Thunderbird, que usa inicio de sesión OAuth normal y no necesita contraseña de
> aplicación.

### 4. Cargar las credenciales

```bash
cp credenciales.env.ejemplo credenciales.env
# editá credenciales.env con tus datos
```

`credenciales.env` está en `.gitignore` y no se sube nunca al repositorio.

---

## Paso 1 — Medir la casilla

Antes de decidir la ruta hay que saber cuánto pesa.

```bash
./1-medir-casilla.py
```

Devuelve cantidad de mensajes y tamaño total. **Ese número decide la ruta:**

- **Entra cómodo en el espacio disponible del dominio** → Ruta A
- **Es grande, o el espacio del dominio está justo** → Ruta B

Ojo con esto: en Workspace el almacenamiento es un pozo compartido entre todas
las cuentas. Copiar la casilla dentro de `info@` no la mueve, la **duplica** —
hasta que se borre la cuenta original, ese espacio se cuenta dos veces. Con
Starter (30 GB por usuario aportados al pozo) se llena rápido.

## Paso 2 — Ver los nombres reales de las carpetas

```bash
./2-listar-carpetas.sh
```

Gmail nombra sus carpetas especiales según el idioma de la interfaz
(`[Gmail]/Todos` o `[Gmail]/All Mail`, `[Gmail]/Enviados` o `[Gmail]/Sent Mail`).
Necesitás los nombres exactos antes de copiar, porque las exclusiones dependen
de ellos.

Anotá cómo se llaman y ajustá el bloque `EXCLUIR` de `3-copiar-a-info.sh` si no
coinciden con los que trae por defecto.

---

## La trampa del correo archivado sin etiqueta

Antes de elegir ruta hay que entender esto, porque decide si la copia sale
completa o no.

En Gmail, un mensaje **archivado que no tiene ninguna etiqueta** existe
únicamente en `[Gmail]/Todos los mensajes`. No está en Recibidos ni en ninguna
carpeta de etiqueta. Si la copia excluye esa carpeta para no duplicar mensajes,
ese correo **no se copia y se pierde** al borrar la cuenta.

En una casilla de 6 años puede ser una porción enorme: todo lo que se archivó
sin clasificar en todo ese tiempo.

La contra de incluirla es que el correo etiquetado queda copiado dos veces —una
en su etiqueta y otra en "Todos"— y ocupa casi el doble.

- **Ruta A** excluye "Todos" por defecto, porque el espacio de Workspace es
  caro. Se incluye con `--incluir-todo`.
- **Ruta B** la incluye siempre, porque en un disco local el espacio no es
  problema y no hay razón para arriesgar una copia incompleta.

## Ruta A — Copiar dentro de `info@`

El correo queda dentro de una casilla que usás todos los días, buscable desde
Gmail como cualquier otro mensaje, con las etiquetas convertidas en carpetas
bajo `Archivo-Florencia/`. No dependés de ningún archivo ni de ninguna
aplicación.

```bash
./3-copiar-a-info.sh                            # simulación, solo etiquetas
./3-copiar-a-info.sh --incluir-todo             # simulación, copia completa
./3-copiar-a-info.sh --incluir-todo --ejecutar  # copia de verdad
```

Corré **siempre la simulación primero** y leé el resumen del final: te dice
cuántos mensajes va a transferir y cuánto espacio ocupan. Si ese número no entra
en el espacio libre del dominio, pasate a la Ruta B.

El proceso es reanudable. Si se corta la conexión o cerrás la terminal, volvé a
correr el mismo comando: detecta lo que ya copió y sigue desde ahí. Con 6 años de
correo esperá varias horas.

## Ruta B — Copia local en la Mac

No consume nada del espacio de Workspace y el archivo queda en un disco tuyo.

**Opción sencilla (sin terminal):** instalá Thunderbird, agregá la cuenta con
inicio de sesión de Google normal, click derecho sobre la cuenta →
*Configuración* → *Sincronización y almacenamiento* → **Descargar todos los
mensajes para uso sin conexión**. Dejalo corriendo hasta que termine. Al final
tenés todo el correo en la Mac, leíble y buscable desde Thunderbird incluso con
la cuenta ya borrada.

**Opción con terminal:**

```bash
./4-copia-local.sh            # simulación
./4-copia-local.sh --ejecutar
```

Genera un Maildir en `~/Archivo-Gmail-Florencia/`. Reanudable igual que la Ruta A.

## Paso 3 — Takeout como respaldo frío

Independientemente de la ruta que elijas, hacé también esto:

1. Entrá a `takeout.google.com` con la cuenta de origen
2. Deseleccioná todo, marcá solo **Correo**
3. Formato `.mbox`, entrega por enlace de descarga, partes de 50 GB
4. Guardá el archivo en un **disco externo**, no en la nube de la cuenta que se
   va a borrar

Tarda días en generarse con una casilla de este tamaño. Pedilo el mismo día que
arranques con todo lo demás — son procesos paralelos, no hay que esperar uno
para empezar el otro.

---

## Antes de apretar el botón de borrar

### Verificar que la copia esté completa

```bash
./5-verificar.sh
```

Compara cantidad de mensajes entre origen y destino, carpeta por carpeta, y
marca las diferencias. **No borres la cuenta hasta que esto cierre.**

### Revisar de qué es dueña esa dirección

Esto es lo que más veces sale mal, y no es el correo.

Si `florencia.patruno@` es el usuario o el mail de recuperación de algún servicio
del negocio, al borrar la cuenta perdés la capacidad de recuperar esa
contraseña. Servicios a revisar, según lo que aparece etiquetado en la casilla
de `info@`:

- MercadoPago
- SamCart
- Thinkific
- PayPal
- Eventbrite
- WebinarJam
- PNC Bank
- MoodleCloud
- El registrador del dominio `elclubdelte.com`

**Migrá esos accesos primero.** Cambiar el mail de recuperación después de borrar
la cuenta no se puede.

### Lo demás

- Archivos de Drive de los que sea dueña (esos sí se transfieren desde la consola)
- Eventos de Calendar
- Grupos de los que sea miembro
- Reglas de reenvío y filtros que apunten a su dirección

### Después de borrar

Pedile al administrador que agregue `florencia.patruno@elclubdelte.com` como
**alias de `info@`**. Es gratis, no consume licencia, y evita que rebote el
correo que le siga llegando durante meses.

---

## Orden recomendado

1. Conseguir acceso a la cuenta de origen
2. Pedir el Takeout (tarda días, que vaya corriendo de fondo)
3. Medir la casilla → decidir Ruta A o B
4. Correr la copia
5. Verificar
6. Migrar los accesos de terceros
7. Recién ahí, borrar
8. Pedir el alias
