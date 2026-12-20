#!/usr/bin/env python3
"""Gera dist/main.luau a partir de src/ + init.luau.

- Inlining: resolve os `require(script...)` relativos (estilo ModuleScript
  do Roblox) e embute cada modulo uma unica vez, na ordem das dependencias.
- Minificacao conservadora: remove comentarios e whitespace seguro, sem
  tocar em strings (curtas, longas, com escapes) nem em long comments.
  Nao renomeia nada, nao reordena codigo, nao remove codigo.
- Uso: python3 tools/build-dist.py [--check]
  --check: so verifica se dist/main.luau esta atualizado (exit 1 se nao).
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
INIT = ROOT / "init.luau"
DIST = ROOT / "dist" / "main.luau"
VERSION_RE = re.compile(r'^Library\.Version = "(?P<version>[^"]+)"$', re.MULTILINE)

REQUIRE_RE = re.compile(
    r"""^(?P<indent>[ \t]*)local\s+(?P<var>[A-Za-z_][A-Za-z0-9_]*)\s*=\s*"""
    r"""require\(script(?P<path>(?:\.[A-Za-z_][A-Za-z0-9_]*|\.Parent)+)\)\s*$"""
)
RETURN_RE = re.compile(r"^return\s+(?P<name>[A-Za-z_][A-Za-z0-9_]*)\s*$")


def resolve_require(requiring_file: Path, path_expr: str) -> Path:
    """Resolve `script[.Parent|.name]*` para um arquivo .luau.

    `script` e o proprio modulo (o arquivo); `.Parent` sobe um nivel e
    `.nome` desce para um filho — igual ao modelo de instancias do Roblox.
    """
    current = requiring_file
    for segment in path_expr.split("."):
        if not segment:
            continue
        if segment == "Parent":
            current = current.parent
        else:
            current = current / segment
    candidate = current.with_suffix(".luau")
    if candidate.is_file():
        return candidate
    if (current / "init.luau").is_file():
        return current / "init.luau"
    raise ValueError(f"require nao resolvido: {path_expr} (de {requiring_file})")


def module_key(path: Path) -> str:
    rel = path.relative_to(ROOT)
    return re.sub(r"[^A-Za-z0-9]+", "_", str(rel.with_suffix("")))


def load_module(path: Path):
    """Devolve (corpo_sem_return, nome_do_return, requires).

    So o `return <Modulo>` FINAL do arquivo (sem indentacao, ultima linha
    nao vazia) e o return do modulo. Returns dentro de funcoes (mesmo
    `return nil`, `return out`, `return true`) fazem parte do corpo e
    nunca sao removidos.
    """
    text = path.read_text(encoding="utf-8")
    lines = text.split("\n")
    # Acha a ultima linha nao vazia: ela deve ser `return <Modulo>`.
    last_idx = None
    for idx in range(len(lines) - 1, -1, -1):
        if lines[idx].strip():
            last_idx = idx
            break
    return_name = None
    if last_idx is not None:
        m = RETURN_RE.match(lines[last_idx])
        # Sem indentacao: e o return do modulo, nao de uma funcao.
        if m and lines[last_idx] == lines[last_idx].lstrip():
            return_name = m.group("name")
            lines = lines[:last_idx] + lines[last_idx + 1:]
    if return_name is None:
        raise ValueError(f"{path}: sem `return <Modulo>` no fim do arquivo")
    requires = []  # (var, caminho_resolvido)
    body_lines = []
    for line in lines:
        rm = REQUIRE_RE.match(line)
        if rm:
            target = resolve_require(path, rm.group("path"))
            requires.append((rm.group("var"), target))
            body_lines.append(f"local {rm.group('var')} = __mod_{module_key(target)}")
            continue
        body_lines.append(line)
    return "\n".join(body_lines).rstrip("\n"), return_name, requires


def collect(entry: Path):
    """DFS pos-ordem: dependencias antes dos dependentes."""
    ordered = []
    seen, visiting = set(), set()
    keys = {}

    def visit(path: Path):
        if path in visiting:
            raise ValueError(f"Dependência circular em {path.relative_to(ROOT)}")
        if path in seen:
            return
        key = module_key(path)
        if key in keys and keys[key] != path:
            raise ValueError(f"Colisão de módulos: {path} e {keys[key]}")
        keys[key] = path
        visiting.add(path)
        _body, _ret, requires = load_module(path)
        for _var, target in requires:
            visit(target)
        visiting.remove(path)
        seen.add(path)
        ordered.append(path)

    visit(entry)
    return ordered


def minify_luau(source: str) -> str:
    """Minificacao conservadora.

    O que faz: remove comentarios de linha e de bloco, colapsa whitespace
    para um espaco so onde dois identificadores/palavras precisam dele, e
    remove espacos ao redor de pontuacao. Nao toca no conteudo de strings
    (curtas com escapes, long strings [[...]] / [==[...]==]) nem de long
    comments dentro de strings.
    O que NAO faz: nao renomeia variaveis, nao remove codigo, nao junta
    linhas de forma a mudar semantica, nao toca em numeros nem em `..`
    (mantem espaco ao redor do operador de concatenacao).
    """
    out = []
    literals = []
    prefix = "EXODUSLITERAL"
    while prefix in source:
        prefix += "_"

    def literal(value):
        token = f"{prefix}{len(literals)}TOKEN"
        literals.append(value)
        return token

    i = 0
    n = len(source)
    while i < n:
        c = source[i]
        # -- comentario (linha ou bloco --[[ ... ]])
        if c == "-" and i + 1 < n and source[i + 1] == "-":
            if source.startswith("--[[", i) or re.match(r"--\[=+\[", source[i:]):
                m = re.match(r"--\[([=]*)\[", source[i:])
                level = m.group(1)
                close = "]" + level + "]"
                end = source.find(close, i + m.end())
                i = n if end == -1 else end + len(close)
                out.append(" ")
                continue
            end = source.find("\n", i)
            i = n if end == -1 else end
            out.append(" ")
            continue
        # string curta "..." ou '...'
        if c in "\"'":
            quote = c
            j = i + 1
            while j < n:
                if source[j] == "\\":
                    j += 2
                    continue
                if source[j] == quote:
                    j += 1
                    break
                if source[j] == "\n":
                    break
                j += 1
            out.append(literal(source[i:j]))
            i = j
            continue
        # long string [[...]] ou [==[...]==]
        if c == "[":
            m = re.match(r"\[([=]*)\[", source[i:])
            if m:
                level = m.group(1)
                close = "]" + level + "]"
                end = source.find(close, i + m.end())
                if end == -1:
                    out.append(literal(source[i:]))
                    i = n
                else:
                    out.append(literal(source[i:end + len(close)]))
                    i = end + len(close)
                continue
        out.append(c)
        i += 1
    collapsed = re.sub(r"\s+", " ", "".join(out))
    # Remove espaco ao redor de pontuacao, exceto ao redor de "..".
    result = []
    merged_tokens = {"--", ">=", "<=", "==", "~=", "//", "::", "->", "[[", "]]",
                     "+=", "-=", "*=", "/=", "%=", "^="}
    for idx, ch in enumerate(collapsed):
        if ch == " ":
            prev = collapsed[idx - 1] if idx > 0 else ""
            nxt = collapsed[idx + 1] if idx + 1 < len(collapsed) else ""
            if prev == "." or nxt == "." or prev + nxt in merged_tokens:
                result.append(ch)
                continue
            if not (prev.isalnum() or prev == "_") or not (nxt.isalnum() or nxt == "_"):
                continue
            result.append(ch)
        else:
            result.append(ch)
    compact = "".join(result).strip()
    return re.sub(rf"{prefix}(\d+)TOKEN", lambda m: literals[int(m.group(1))], compact)


def build() -> tuple[str, int, int]:
    ordered = collect(INIT)
    chunks = []
    for path in ordered:
        body, ret, _req = load_module(path)
        key = module_key(path)
        if path == INIT:
            init_body = body
            continue
        wrapped = f"local __mod_{key}=(function()\n{body}\nreturn {ret}\nend)()"
        chunks.append(wrapped)
    bundle = "\n".join(chunks) + "\n" + init_body + f"\nreturn ExodusUi\n"
    minified = minify_luau(bundle)
    version = VERSION_RE.search(init_body)
    if not version:
        raise ValueError("Library.Version ausente no entrypoint")
    header = (
        f"-- ExodusUi v{version['version']} (generated; do not edit by hand)\n"
        "-- Gerado por tools/build-dist.py a partir de src/ + init.luau.\n"
    )
    attribution = (ROOT / "assets/LUCIDE-LICENSE.txt").read_text(encoding="utf-8")
    header += "-- Stroke geometry from Lucide 0.468.0.\n--[=[\n" + attribution + "]=]\n"
    return header + minified + "\n", len(bundle.encode("utf-8")), len(minified.encode("utf-8"))


def main() -> int:
    check_only = "--check" in sys.argv
    output, unminified_len, minified_len = build()
    if check_only:
        current = DIST.read_text(encoding="utf-8") if DIST.is_file() else ""
        if current != output:
            print("dist/main.luau desatualizado. Rode: python3 tools/build-dist.py")
            return 1
        print("dist/main.luau atualizado.")
        return 0
    DIST.parent.mkdir(parents=True, exist_ok=True)
    DIST.write_text(output, encoding="utf-8")
    saved = 100.0 * (unminified_len - minified_len) / max(unminified_len, 1)
    print(f"dist/main.luau gerado: {unminified_len} -> {minified_len} bytes "
          f"(-{saved:.1f}% pela minificacao conservadora)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
