#!/usr/bin/env bash
# RUTA A — Copia la casilla de origen dentro de la cuenta de destino.
#
# Todo queda bajo una carpeta (por defecto "Archivo-Florencia"), con las
# etiquetas de Gmail convertidas en subcarpetas. El correo se puede buscar desde
# Gmail como cualquier otro mensaje, sin depender de ningún archivo.
#
# Uso:  ./3-copiar-a-info.sh                  simulación, no copia nada
#       ./3-copiar-a-info.sh --ejecutar       copia de verdad
#       ./3-copiar-a-info.sh --incluir-todo   agrega "Todos los mensajes"
#
# Es reanudable: si se corta, volvé a correr el mismo comando y sigue desde
# donde quedó.
#
# SOBRE --incluir-todo — leer antes de decidir:
# En Gmail, un mensaje archivado que no tenga ninguna etiqueta existe SOLO en
# "[Gmail]/Todos los mensajes". Si esa carpeta se excluye, esos mensajes no se
# copian y se pierden al borrar la cuenta.
#   - Sin la opción: se copian las etiquetas. Estructura prolija, ocupa lo
#     mínimo, pero deja afuera el correo archivado sin etiqueta.
#   - Con la opción: se copia además "Todos los mensajes" completo, bajo
#     Archivo-Florencia/_TODO. Nada se pierde, pero ocupa casi el doble porque
#     el correo etiquetado queda copiado dos veces.
# Para un rescate definitivo lo correcto es --incluir-todo. Si el espacio del
# dominio no da, usá la Ruta B (copia local), donde el disco no es problema.
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/comun.sh"

INCLUIR_TODO=0
argumentos_restantes=()
for arg in "$@"; do
  if [[ "$arg" == "--incluir-todo" ]]; then
    INCLUIR_TODO=1
  else
    argumentos_restantes+=("$arg")
  fi
done
parsear_argumentos "${argumentos_restantes[@]+"${argumentos_restantes[@]}"}"

cargar_credenciales
exigir_credenciales_destino
exigir_comando imapsync

CARPETA="${CARPETA_DESTINO:-Archivo-Florencia}"

# Carpetas que NO se copian porque duplicarían mensajes ya presentes en sus
# etiquetas, o porque no vale la pena traerlas.
#
# IMPORTANTE: estos nombres dependen del idioma de la interfaz de Gmail.
# Corré ./2-listar-carpetas.sh y ajustá esta lista si no coinciden.
# "Enviados"/"Sent Mail" y "Borradores"/"Drafts" NO se excluyen a propósito:
# esos sí los querés.
EXCLUIR=(
  '^\[Gmail\]/Important$'     '^\[Gmail\]/Importantes$'
  '^\[Gmail\]/Starred$'       '^\[Gmail\]/Destacados$'
  '^\[Gmail\]/Trash$'         '^\[Gmail\]/Papelera$'
  '^\[Gmail\]/Spam$'
)

# "Todos los mensajes" se excluye salvo que se pida explícitamente. Ver la nota
# de la cabecera: incluirla es lo único que garantiza no perder el correo
# archivado sin etiqueta, al costo de casi duplicar el espacio.
if (( INCLUIR_TODO )); then
  args_traduccion=(--regextrans2 "s,^\\[Gmail\\]/(All Mail|Todos los mensajes|Todos)\$,${CARPETA}/_TODO,")
else
  EXCLUIR+=(
    '^\[Gmail\]/All Mail$'
    '^\[Gmail\]/Todos los mensajes$'
    '^\[Gmail\]/Todos$'
  )
  args_traduccion=()
fi

# Anida el resto del árbol bajo una única carpeta del destino, para no mezclarlo
# con el correo propio de la cuenta de destino.
args_traduccion+=(--regextrans2 "s,^(?!${CARPETA}/),${CARPETA}/,")

args_exclusion=()
for patron in "${EXCLUIR[@]}"; do
  args_exclusion+=(--exclude "$patron")
done

echo "Origen:  $ORIGEN_USUARIO"
echo "Destino: $DESTINO_USUARIO  →  carpeta $CARPETA/"
if (( INCLUIR_TODO )); then
  echo "Alcance: etiquetas + 'Todos los mensajes' (copia completa, ocupa casi el doble)"
else
  aviso "Alcance: solo etiquetas — el correo archivado SIN etiqueta no se copia."
  aviso "         Para una copia completa agregá --incluir-todo."
fi
echo
banner_modo

if (( EJECUTAR )); then
  aviso "Con 6 años de correo esto puede tardar varias horas."
  aviso "Podés cortarlo con Ctrl-C y retomarlo después con el mismo comando."
  echo
  read -r -p "¿Seguimos? Escribí SI para continuar: " confirmacion
  [[ "$confirmacion" == "SI" ]] || abortar "Cancelado."
  echo
fi

crear_archivos_password

REGISTRO="$DIR/registro-copia-$(date +%Y%m%d-%H%M%S).log"

comando=(
  imapsync
  --gmail1
  --user1 "$ORIGEN_USUARIO"
  --passfile1 "$PASSFILE_ORIGEN"
  --gmail2
  --user2 "$DESTINO_USUARIO"
  --passfile2 "$PASSFILE_DESTINO"

  "${args_traduccion[@]}"
  "${args_exclusion[@]}"

  # En Gmail un mismo mensaje aparece bajo cada etiqueta que tenga. Esto evita
  # subirlo una vez por etiqueta.
  --skipcrossduplicates

  # Acelera las corridas sucesivas: identifica lo ya copiado por UID en vez de
  # recalcular el contenido.
  --useuid

  --nofoldersizes
  --errorsmax 50
)

(( EJECUTAR )) || comando+=(--dry)

echo "Registro: $REGISTRO"
echo

set +e
"${comando[@]}" 2>&1 | tee "$REGISTRO"
salida=${PIPESTATUS[0]}
set -e

echo
if (( salida != 0 )); then
  rojo "imapsync terminó con código $salida. Revisá $REGISTRO."
  rojo "Si fue un corte de conexión, volvé a correr el mismo comando: retoma solo."
  exit "$salida"
fi

if (( EJECUTAR )); then
  verde "Copia terminada. Ahora corré ./5-verificar.sh antes de borrar nada."
else
  verde "Simulación terminada. Leé el resumen del final del registro:"
  verde "  - 'Total bytes transferred' es lo que va a ocupar en el destino"
  verde "  - 'Messages transferred' es cuántos mensajes va a copiar"
  echo
  verde "Si los números tienen sentido, corré:  ./3-copiar-a-info.sh --ejecutar"
fi
