#!/usr/bin/env bash
# Compara origen y destino carpeta por carpeta antes de borrar la cuenta.
#
# No borres nada hasta que esto cierre.
#
# Uso:  ./5-verificar.sh          verifica la Ruta A (copia dentro de info@)
#       ./5-verificar.sh --local  verifica la Ruta B (copia local en la Mac)
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/comun.sh"

MODO_LOCAL=0
[[ "${1:-}" == "--local" ]] && MODO_LOCAL=1

cargar_credenciales

if (( MODO_LOCAL )); then
  DESTINO="${DESTINO_LOCAL:-$HOME/Archivo-Gmail-Florencia}"
  [[ -d "$DESTINO" ]] || abortar "No existe $DESTINO — ¿corriste 4-copia-local.sh?"

  echo "Verificando copia local en $DESTINO"
  echo

  archivos=$(find "$DESTINO" -type f \( -path '*/cur/*' -o -path '*/new/*' \) | wc -l)
  carpetas=$(find "$DESTINO" -type d -name cur | wc -l)
  peso=$(du -sh "$DESTINO" | cut -f1)

  printf '  Carpetas descargadas: %s\n' "$(echo "$carpetas" | tr -d ' ')"
  printf '  Mensajes en disco:    %s\n' "$(echo "$archivos" | tr -d ' ')"
  printf '  Espacio ocupado:      %s\n' "$peso"
  echo
  aviso "Compará esos números con lo que informó ./1-medir-casilla.py"
  aviso "Los mensajes en disco deberían superar el total medido, porque el correo"
  aviso "etiquetado aparece tanto en su etiqueta como en 'Todos los mensajes'."
  echo
  aviso "Verificación final recomendada: abrí la copia en Thunderbird y buscá"
  aviso "tres o cuatro mensajes viejos que sepas que existen."
  exit 0
fi

exigir_credenciales_destino
exigir_comando imapsync

CARPETA="${CARPETA_DESTINO:-Archivo-Florencia}"

echo "Comparando:"
echo "  Origen:  $ORIGEN_USUARIO"
echo "  Destino: $DESTINO_USUARIO / $CARPETA"
echo

crear_archivos_password

# --justfoldersizes informa cantidad de mensajes y bytes de cada lado sin
# transferir nada.
imapsync \
  --gmail1 \
  --user1 "$ORIGEN_USUARIO" \
  --passfile1 "$PASSFILE_ORIGEN" \
  --gmail2 \
  --user2 "$DESTINO_USUARIO" \
  --passfile2 "$PASSFILE_DESTINO" \
  --regextrans2 "s,^(?!${CARPETA}/),${CARPETA}/," \
  --justfoldersizes \
  --dry 2>&1 | tee "$DIR/registro-verificacion-$(date +%Y%m%d-%H%M%S).log"

echo
aviso "Revisá la tabla de arriba: para cada carpeta, la cantidad de mensajes del"
aviso "origen y la del destino tienen que coincidir."
echo
aviso "Si alguna no cierra, volvé a correr ./3-copiar-a-info.sh --ejecutar:"
aviso "copia solo lo que falta."
echo
rojo "NO borres la cuenta hasta que todas las carpetas coincidan y hayas migrado"
rojo "los accesos de terceros que usan esa dirección (ver README)."
