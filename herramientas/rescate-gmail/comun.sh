#!/usr/bin/env bash
# Funciones compartidas por los scripts de rescate.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

rojo()  { printf '\033[31m%s\033[0m\n' "$*"; }
verde() { printf '\033[32m%s\033[0m\n' "$*"; }
aviso() { printf '\033[33m%s\033[0m\n' "$*"; }

abortar() { rojo "ERROR: $*"; exit 1; }

cargar_credenciales() {
  local archivo="$DIR/credenciales.env"
  [[ -f "$archivo" ]] || abortar \
    "Falta $archivo — copiá credenciales.env.ejemplo y completalo."
  # shellcheck disable=SC1090
  set -a; source "$archivo"; set +a

  [[ -n "${ORIGEN_USUARIO:-}"  ]] || abortar "ORIGEN_USUARIO está vacío."
  [[ -n "${ORIGEN_PASSWORD:-}" ]] || abortar "ORIGEN_PASSWORD está vacío."
}

exigir_credenciales_destino() {
  [[ -n "${DESTINO_USUARIO:-}"  ]] || abortar "DESTINO_USUARIO está vacío."
  [[ -n "${DESTINO_PASSWORD:-}" ]] || abortar "DESTINO_PASSWORD está vacío."
}

exigir_comando() {
  command -v "$1" >/dev/null 2>&1 || abortar \
    "Falta el comando '$1'. Instalalo con:  brew install ${2:-$1}"
}

# Escribe las contraseñas en archivos temporales con permisos 600 para no
# pasarlas por la línea de comandos, donde quedarían visibles en `ps`.
crear_archivos_password() {
  PASSFILE_DIR="$(mktemp -d)"
  chmod 700 "$PASSFILE_DIR"
  trap 'rm -rf "$PASSFILE_DIR"' EXIT

  PASSFILE_ORIGEN="$PASSFILE_DIR/origen"
  printf '%s' "$ORIGEN_PASSWORD" > "$PASSFILE_ORIGEN"
  chmod 600 "$PASSFILE_ORIGEN"

  if [[ -n "${DESTINO_PASSWORD:-}" ]]; then
    PASSFILE_DESTINO="$PASSFILE_DIR/destino"
    printf '%s' "$DESTINO_PASSWORD" > "$PASSFILE_DESTINO"
    chmod 600 "$PASSFILE_DESTINO"
  fi
}

# Los scripts simulan por defecto. Copiar de verdad requiere --ejecutar.
EJECUTAR=0
parsear_argumentos() {
  for arg in "$@"; do
    case "$arg" in
      --ejecutar) EJECUTAR=1 ;;
      -h|--help)  sed -n '2,/^set -euo/p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
      *) abortar "Argumento desconocido: $arg" ;;
    esac
  done
}

banner_modo() {
  if (( EJECUTAR )); then
    aviso "MODO REAL — se van a copiar mensajes."
  else
    verde "MODO SIMULACIÓN — no se copia nada. Agregá --ejecutar para hacerlo en serio."
  fi
  echo
}
