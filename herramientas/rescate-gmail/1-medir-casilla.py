#!/usr/bin/env python3
"""Mide una casilla de Gmail por IMAP: cantidad de mensajes y espacio ocupado.

El número que devuelve decide la estrategia de rescate: si la casilla entra
cómoda en el espacio disponible del dominio, se puede copiar a otra cuenta de
Workspace; si es grande, conviene bajarla a un disco local.

Uso:  ./1-medir-casilla.py [--detalle]

  --detalle   además del total, desglosa el tamaño por carpeta

Lee las credenciales de `credenciales.env`. Solo lee: no modifica, mueve ni
borra nada de la casilla.
"""
import imaplib
import re
import socket
import sys
from pathlib import Path

SERVIDOR = "imap.gmail.com"

# Sin esto, una red que bloquea el puerto 993 deja el script colgado sin decir
# nada en vez de dar un error.
TIEMPO_LIMITE_CONEXION = 20
TIEMPO_LIMITE_LECTURA = 300

# Carpetas que agrupan mensajes ya contados en otras carpetas. Se excluyen del
# total para no inflarlo: en Gmail un mensaje etiquetado aparece a la vez en su
# etiqueta y en "Todos".
CARPETAS_AGREGADAS = {
    "[Gmail]/All Mail", "[Gmail]/Todos", "[Gmail]/Todos los mensajes",
    "[Gmail]/Important", "[Gmail]/Importantes",
    "[Gmail]/Starred", "[Gmail]/Destacados",
}


def cargar_credenciales():
    archivo = Path(__file__).resolve().parent / "credenciales.env"
    if not archivo.exists():
        sys.exit("ERROR: falta credenciales.env — copiá credenciales.env.ejemplo "
                 "y completalo.")
    datos = {}
    for linea in archivo.read_text().splitlines():
        linea = linea.strip()
        if not linea or linea.startswith("#") or "=" not in linea:
            continue
        clave, valor = linea.split("=", 1)
        datos[clave.strip()] = valor.strip().strip('"').strip("'")

    usuario = datos.get("ORIGEN_USUARIO", "")
    password = datos.get("ORIGEN_PASSWORD", "")
    if not usuario or not password:
        sys.exit("ERROR: ORIGEN_USUARIO u ORIGEN_PASSWORD están vacíos en "
                 "credenciales.env.")
    return usuario, password.replace(" ", "")


def listar_carpetas(conexion):
    estado, datos = conexion.list()
    if estado != "OK":
        sys.exit("ERROR: no se pudieron listar las carpetas.")
    carpetas = []
    for cruda in datos:
        if not cruda:
            continue
        texto = cruda.decode("utf-8", errors="replace")
        # Formato:  (\HasNoChildren) "/" "NOMBRE"
        match = re.match(r'\((?P<flags>[^)]*)\)\s+"[^"]*"\s+(?P<nombre>.*)$', texto)
        if not match:
            continue
        if "\\Noselect" in match.group("flags"):
            continue
        nombre = match.group("nombre").strip().strip('"')
        carpetas.append(nombre)
    return carpetas


def medir_carpeta(conexion, carpeta):
    """Devuelve (cantidad, bytes) de una carpeta, o None si no se puede abrir."""
    estado, datos = conexion.select(f'"{carpeta}"', readonly=True)
    if estado != "OK":
        return None
    try:
        cantidad = int(datos[0])
    except (ValueError, IndexError, TypeError):
        return None
    if cantidad == 0:
        return 0, 0

    total = 0
    # Se pide en bloques para no armar una respuesta gigante de una sola vez.
    BLOQUE = 2000
    for inicio in range(1, cantidad + 1, BLOQUE):
        fin = min(inicio + BLOQUE - 1, cantidad)
        estado, respuesta = conexion.fetch(f"{inicio}:{fin}", "(RFC822.SIZE)")
        if estado != "OK":
            continue
        for item in respuesta:
            if not item:
                continue
            texto = item.decode("utf-8", errors="replace") if isinstance(
                item, bytes) else str(item)
            for encontrado in re.findall(r"RFC822\.SIZE\s+(\d+)", texto):
                total += int(encontrado)
    return cantidad, total


def humano(n_bytes):
    valor = float(n_bytes)
    for unidad in ("B", "KB", "MB", "GB", "TB"):
        if valor < 1024 or unidad == "TB":
            return f"{valor:,.1f} {unidad}".replace(",", ".")
        valor /= 1024


def main():
    detalle = "--detalle" in sys.argv[1:]
    usuario, password = cargar_credenciales()

    print(f"Conectando a {SERVIDOR} como {usuario} ...")
    try:
        conexion = imaplib.IMAP4_SSL(SERVIDOR, timeout=TIEMPO_LIMITE_CONEXION)
    except (OSError, socket.timeout) as e:
        sys.exit(
            f"ERROR: no se pudo conectar a {SERVIDOR}:993 — {e}\n\n"
            "El puerto IMAP está bloqueado o no hay salida a internet. Algunas\n"
            "redes corporativas y de cafés lo filtran; probá desde otra conexión."
        )

    # Medir carpetas grandes lleva minutos: el límite de lectura va aparte del
    # de conexión para no cortar una descarga que está avanzando bien.
    conexion.sock.settimeout(TIEMPO_LIMITE_LECTURA)

    try:
        conexion.login(usuario, password)
    except imaplib.IMAP4.error as e:
        sys.exit(
            f"ERROR de autenticación: {e}\n\n"
            "Causas habituales:\n"
            "  - La contraseña no es una contraseña de aplicación (myaccount.google.com/apppasswords)\n"
            "  - IMAP no está habilitado en Gmail → Configuración → Reenvío y correo POP/IMAP\n"
            "  - El administrador del dominio bloqueó las contraseñas de aplicación"
        )

    carpetas = listar_carpetas(conexion)
    print(f"Se encontraron {len(carpetas)} carpetas. Midiendo (puede tardar varios "
          "minutos)...\n")

    filas = []
    total_mensajes = total_bytes = 0
    ilegibles = []

    for i, carpeta in enumerate(carpetas, 1):
        print(f"  [{i}/{len(carpetas)}] {carpeta}", end="\r", flush=True)
        resultado = medir_carpeta(conexion, carpeta)
        if resultado is None:
            ilegibles.append(carpeta)
            continue
        cantidad, tamanio = resultado
        filas.append((carpeta, cantidad, tamanio))
        if carpeta not in CARPETAS_AGREGADAS:
            total_mensajes += cantidad
            total_bytes += tamanio

    conexion.logout()
    print(" " * 78, end="\r")

    if detalle:
        print(f"{'CARPETA':<52}{'MENSAJES':>10}{'TAMAÑO':>14}")
        print("-" * 76)
        for carpeta, cantidad, tamanio in sorted(
                filas, key=lambda f: f[2], reverse=True):
            marca = " *" if carpeta in CARPETAS_AGREGADAS else ""
            print(f"{(carpeta + marca)[:52]:<52}{cantidad:>10,}{humano(tamanio):>14}"
                  .replace(",", "."))
        print("-" * 76)
        print("  * carpeta agregada: sus mensajes ya se cuentan en otras carpetas, "
              "no suma al total\n")

    agregadas = [f for f in filas if f[0] in CARPETAS_AGREGADAS]
    if agregadas:
        mayor = max(agregadas, key=lambda f: f[2])
        print(f"Referencia — {mayor[0]}: {mayor[1]:,} mensajes, {humano(mayor[2])}"
              .replace(",", "."))

    print(f"\nTOTAL (sin duplicar carpetas agregadas):")
    print(f"  Mensajes: {total_mensajes:,}".replace(",", "."))
    print(f"  Tamaño:   {humano(total_bytes)}")

    if ilegibles:
        print(f"\nNo se pudieron leer {len(ilegibles)} carpetas: "
              f"{', '.join(ilegibles[:5])}"
              f"{' ...' if len(ilegibles) > 5 else ''}")

    gb = total_bytes / (1024 ** 3)
    print("\n" + "=" * 76)
    if gb < 5:
        print("Casilla chica. Cualquiera de las dos rutas sirve; la Ruta A")
        print("(copiar dentro de info@) es la más cómoda.")
    elif gb < 15:
        print("Casilla mediana. La Ruta A sirve si el dominio tiene espacio libre.")
        print("Acordate de que hasta borrar la cuenta original el espacio se")
        print("cuenta DOS veces.")
    else:
        print("Casilla grande. Conviene la Ruta B (copia local en la Mac): no")
        print("consume espacio de Workspace y no arriesga llenar el pozo del")
        print("dominio.")
    print("=" * 76)


if __name__ == "__main__":
    main()
