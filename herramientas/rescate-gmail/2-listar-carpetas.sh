#!/usr/bin/env bash
# Lista las carpetas de la casilla de origen.
#
# Gmail nombra sus carpetas especiales según el idioma de la interfaz:
# "[Gmail]/Todos" o "[Gmail]/All Mail", "[Gmail]/Enviados" o "[Gmail]/Sent Mail".
# Hay que saber los nombres exactos antes de copiar, porque las exclusiones del
# script 3 dependen de ellos.
#
# Uso:  ./2-listar-carpetas.sh
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/comun.sh"

cargar_credenciales
exigir_comando imapsync

echo "Carpetas de $ORIGEN_USUARIO"
echo

crear_archivos_password

imapsync \
  --gmail1 \
  --user1 "$ORIGEN_USUARIO" \
  --passfile1 "$PASSFILE_ORIGEN" \
  --gmail2 \
  --user2 "$ORIGEN_USUARIO" \
  --passfile2 "$PASSFILE_ORIGEN" \
  --justfolders \
  --justconnect 2>/dev/null || true

# --justconnect solo verifica la conexión. El listado real sale de acá:
imapsync \
  --gmail1 \
  --user1 "$ORIGEN_USUARIO" \
  --passfile1 "$PASSFILE_ORIGEN" \
  --gmail2 \
  --user2 "$ORIGEN_USUARIO" \
  --passfile2 "$PASSFILE_ORIGEN" \
  --justfolders \
  --dry \
  --nofoldersizes 2>&1 | sed -n '/Folders list/,/^$/p'

echo
aviso "Anotá cómo se llaman exactamente las carpetas bajo [Gmail]."
aviso "Si no coinciden con las del bloque EXCLUIR de 3-copiar-a-info.sh, ajustalo."
