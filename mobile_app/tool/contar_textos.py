"""Cuenta los textos visibles escritos dentro de los widgets (GTA S7, ítem 9).

Uso:  python tool/contar_textos.py            (desde mobile_app/)
      python tool/contar_textos.py --detalle  (lista cada texto con su línea)

Regla de conteo (heurística documentada en docs/plan_recursos.md):
- Se recorren los literales de cadena de cada archivo .dart (comillas simples o
  dobles; se omiten comentarios, líneas import/export/part y cadenas r'...').
- Literales adyacentes ('a' 'b') cuentan como UN texto.
- Se descartan cadenas sin letras, claves técnicas (Key('...'), claves de JSON
  json['...'], códigos en MAYÚSCULAS_CON_GUION como 'ACTIVO') y rutas/URLs.
- Lo que queda es un texto que el usuario puede leer en pantalla y que debería
  vivir en lib/l10n/app_es.arb.
"""
from __future__ import annotations

import re
import sys
from collections import Counter
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent / "lib"

CADENA = re.compile(r"""(?<![A-Za-z0-9_])(r?)('(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*")""")
TECNICA = re.compile(
    r"""(Key\(\s*$|\[\s*$|json\[\s*$|\bcodigo\s*==\s*$|desdeCodigo\(\s*$|['"]\s*:\s*$|headers|Uri|baseUrl|path:\s*$)"""
)


def quitar_comentarios(linea: str) -> str:
    dentro = None
    i = 0
    while i < len(linea):
        c = linea[i]
        if dentro:
            if c == "\\":
                i += 2
                continue
            if c == dentro:
                dentro = None
        elif c in "'\"":
            dentro = c
        elif linea.startswith("//", i):
            return linea[:i]
        i += 1
    return linea


def textos_de(archivo: Path) -> list[tuple[int, str]]:
    resultado: list[tuple[int, str]] = []
    en_bloque = False
    pendiente: tuple[int, str] | None = None
    for n, cruda in enumerate(archivo.read_text(encoding="utf-8").splitlines(), 1):
        linea = cruda
        if en_bloque:
            if "*/" in linea:
                linea = linea.split("*/", 1)[1]
                en_bloque = False
            else:
                continue
        if "/*" in linea and "*/" not in linea:
            linea, en_bloque = linea.split("/*", 1)[0], True
        linea = quitar_comentarios(linea)
        s = linea.strip()
        if s.startswith(("import ", "export ", "part ", "library")):
            continue
        fin = 0
        for m in CADENA.finditer(linea):
            crudo, literal = m.group(1), m.group(2)
            antes = linea[: m.start()]
            contenido = literal[1:-1]
            if pendiente and not antes[fin:].strip() and fin:
                # literal adyacente en la misma línea: se une al anterior
                pendiente = (pendiente[0], pendiente[1] + contenido)
                fin = m.end()
                continue
            if pendiente and not antes.strip() and resultado_prev_continua(pendiente):
                pendiente = (pendiente[0], pendiente[1] + contenido)
                fin = m.end()
                continue
            if pendiente:
                resultado.append(pendiente)
                pendiente = None
            fin = m.end()
            despues = linea[m.end():].lstrip()
            if crudo or TECNICA.search(antes) or despues.startswith(("]", ":")) and "?" not in antes[-3:]:
                continue
            pendiente = (n, contenido)
        if pendiente and not linea.rstrip().endswith(("'", '"')):
            resultado.append(pendiente)
            pendiente = None
    if pendiente:
        resultado.append(pendiente)
    return [(n, t) for n, t in resultado if es_visible(t)]


def resultado_prev_continua(p: tuple[int, str]) -> bool:
    return True


def es_visible(texto: str) -> bool:
    # quita interpolaciones, también las que quedaron cortadas por una comilla
    limpio = re.sub(r"\$\{[^}]*(\}|$)|\$\w+", "", texto)
    if not re.search(r"[A-Za-zÁÉÍÓÚáéíóúÑñ]{2,}", limpio):
        return False
    if re.fullmatch(r"[A-Z0-9_]+", texto):  # códigos del contrato: ACTIVO, EN_GRACIA
        return False
    if re.fullmatch(r"[a-z0-9_\-./]+", texto):  # claves json, rutas, ids
        return False
    if texto.startswith(("http", "/", "application/", "Bearer", "#")):
        return False
    # ejemplos de formato que no se traducen: ABC-1234, LJ-7F3K-92QD, LJ-${...}
    if re.fullmatch(r"[A-Z]{2,3}-[A-Z0-9${}().\w-]*", texto):
        return False
    # mensajes solo para desarrolladores (toString / assert)
    if re.match(r"\w+\(\$", texto) or texto.startswith("Se envía exactamente"):
        return False
    return True


def main() -> None:
    detalle = "--detalle" in sys.argv
    conteo: Counter[str] = Counter()
    for archivo in sorted(RAIZ.rglob("*.dart")):
        if "l10n" in archivo.parts:  # código generado desde los ARB
            continue
        textos = textos_de(archivo)
        if not textos:
            continue
        rel = archivo.relative_to(RAIZ.parent).as_posix()
        conteo[rel] = len(textos)
        if detalle:
            for n, t in textos:
                print(f"{rel}:{n}: {t}")
    if detalle:
        print()
    total = 0
    for rel, c in sorted(conteo.items(), key=lambda kv: (-kv[1], kv[0])):
        print(f"{c:4d}  {rel}")
        total += c
    print(f"{total:4d}  TOTAL ({len(conteo)} archivos)")


if __name__ == "__main__":
    main()
