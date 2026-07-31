#!/usr/bin/env bash
# RUTA B — Baja la casilla completa a un disco de la Mac (formato Maildir).
#
# No consume espacio de Workspace. Copia TODO: las etiquetas (para conservar la
# estructura) y "Todos los mensajes" (que garantiza no perder el correo
# archivado sin etiqueta). Localmente el disco es barato, así que no hay motivo
# para elegir entre las dos cosas.
#
# El resultado se lee con Thunderbird, mutt, o cualquier cliente que abra
# Maildir — incluso con la cuenta de Google ya borrada.
#
# Uso:  ./4-copia-local.sh              simulación
#       ./4-copia-local.sh --ejecutar   baja el correo
#
# Reanudable: si se corta, volvé a correr el mismo comando.
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/comun.sh"

parsear_argumentos "$@"
cargar_credenciales
exigir_comando mbsync isync

DESTINO="${DESTINO_LOCAL:-$HOME/Archivo-Gmail-Florencia}"
CONFIG="$DIR/.mbsyncrc"
PASS_GUARDADA="$DIR/.password-origen"

echo "Origen:  $ORIGEN_USUARIO"
echo "Destino: $DESTINO"
echo
banner_modo

# mbsync lee la contraseña con un comando externo, para no dejarla en el archivo
# de configuración en texto plano.
printf '%s' "${ORIGEN_PASSWORD// /}" > "$PASS_GUARDADA"
chmod 600 "$PASS_GUARDADA"

# El certificado raíz del sistema en macOS. En Linux suele ser
# /etc/ssl/certs/ca-certificates.crt.
CERTIFICADOS="/etc/ssl/cert.pem"
[[ -f "$CERTIFICADOS" ]] || CERTIFICADOS="/etc/ssl/certs/ca-certificates.crt"

cat > "$CONFIG" <<CONFIGURACION
# Generado por 4-copia-local.sh — no editar a mano, se sobrescribe.

IMAPAccount origen
Host imap.gmail.com
Port 993
User ${ORIGEN_USUARIO}
PassCmd "cat '${PASS_GUARDADA}'"
TLSType IMAPS
CertificateFile ${CERTIFICADOS}
# Gmail corta las conexiones que piden demasiado en paralelo.
PipelineDepth 10

IMAPStore remoto
Account origen

MaildirStore local
Subfolders Verbatim
Path ${DESTINO}/
Inbox ${DESTINO}/Recibidos

Channel rescate
Far :remoto:
Near :local:
# Se copia todo menos Spam y Papelera. "Todos los mensajes" entra a propósito:
# es lo único que contiene el correo archivado que no tiene ninguna etiqueta.
Patterns * "![Gmail]/Spam" "![Gmail]/Trash" "![Gmail]/Papelera"
Create Near
SyncState *
# Solo descarga. Nunca escribe ni borra nada en la cuenta de Gmail.
Sync Pull
Expunge None
CONFIGURACION

chmod 600 "$CONFIG"

if (( ! EJECUTAR )); then
  echo "Configuración generada en $CONFIG"
  echo
  echo "Carpetas que se van a descargar:"
  mbsync -c "$CONFIG" --list rescate 2>&1 | sed 's/^/  /'
  echo
  verde "Si la lista tiene sentido, corré:  ./4-copia-local.sh --ejecutar"
  exit 0
fi

mkdir -p "$DESTINO"

aviso "Con 6 años de correo esto puede tardar varias horas."
aviso "Podés cortarlo con Ctrl-C y retomarlo con el mismo comando."
echo

REGISTRO="$DIR/registro-local-$(date +%Y%m%d-%H%M%S).log"
echo "Registro: $REGISTRO"
echo

set +e
mbsync -c "$CONFIG" --verbose rescate 2>&1 | tee "$REGISTRO"
salida=${PIPESTATUS[0]}
set -e

echo
if (( salida != 0 )); then
  rojo "mbsync terminó con código $salida. Revisá $REGISTRO."
  rojo "Si fue un corte de conexión, volvé a correr el mismo comando: retoma solo."
  exit "$salida"
fi

echo "Mensajes descargados:"
find "$DESTINO" -type f -path '*/cur/*' | wc -l | sed 's/^/  /'
echo "Espacio ocupado:"
du -sh "$DESTINO" | sed 's/^/  /'

echo
verde "Copia local terminada en $DESTINO"
verde "Para leerla: Thunderbird → Archivo → Nuevo → Cuenta de correo local,"
verde "o importá la carpeta con la extensión ImportExportTools NG."
echo
aviso "Guardá una segunda copia en un disco externo antes de borrar la cuenta."
