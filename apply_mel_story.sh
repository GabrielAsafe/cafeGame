#!/usr/bin/env bash
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(pwd)
PATCH="$HERE/mel_story.patch"
MODE=${1:---check}
if [[ ! -f project.godot || ! -f main.gd ]] || ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo 'Executa este script na raiz Git do teu projeto Godot (onde está project.godot).' >&2; exit 1
fi
if [[ "$(git rev-parse --show-toplevel)" != "$ROOT" ]]; then
  echo 'A raiz Git deve coincidir com a raiz do projeto.' >&2; exit 1
fi
check_patch() {
  git apply --check "$PATCH"
  echo 'OK: patch de código aplicável. Nenhum ficheiro alterado.'
}
case "$MODE" in
  --check) check_patch ;;
  --apply)
    check_patch
    git apply "$PATCH"
    # Nunca substituir PNGs locais: o utilizador pode ter versões próprias.
    while IFS= read -r -d '' src; do
      rel=${src#"$HERE/assets/"}
      if [[ -e "$ROOT/$rel" || -L "$ROOT/$rel" ]]; then
        printf 'Preservado: %s\n' "$rel"
      else
        mkdir -p -- "$(dirname -- "$ROOT/$rel")"
        cp -- "$src" "$ROOT/$rel"
        printf 'Adicionado: %s\n' "$rel"
      fi
    done < <(find "$HERE/assets" -type f -print0)
    echo 'OK: aplicado ao working tree. Nada foi committed.'
    git status --short
    ;;
  --rollback)
    git apply --reverse --check "$PATCH"
    git apply --reverse "$PATCH"
    echo 'OK: alterações de código revertidas. PNGs e saves foram preservados.'
    ;;
  --doctor)
    python3 - "$HERE" <<'PY'
import pathlib,sys,re
root=pathlib.Path('.'); bundle=pathlib.Path(sys.argv[1]); missing=[]
paths=set()
for l in (bundle/'mel_story.patch').read_text().splitlines():
 if l.startswith('+') and not l.startswith('+++'):
  paths.update(re.findall(r'res://([^"\n]+?\.(?:gd|tscn|tres|png))"',l))
for p in sorted(paths):
 if not (root/p).exists(): missing.append(p)
for p in missing: print('FALTA:',p)
print(f'Referências explícitas novas verificadas: {len(paths)}; inexistentes: {len(missing)}')
if missing: print('Recursos opcionais de personagens/salas podem estar apenas no teu computador; revê os caminhos.')
print('Nota: este teste não substitui a compilação do Godot nem verifica recursos antigos.')
PY
    ;;
  --smoke)
    BIN=${GODOT_BIN:-}
    if [[ -z "$BIN" ]]; then BIN=$(command -v godot || command -v godot4 || true); fi
    if [[ -z "$BIN" || ! -x "$BIN" ]]; then echo 'Godot não encontrado. Usa GODOT_BIN=/caminho/para/godot.' >&2; exit 1; fi
    TEMP=$(mktemp -d); trap 'rm -rf -- "$TEMP"' EXIT
    export XDG_DATA_HOME="$TEMP/data" XDG_CONFIG_HOME="$TEMP/config"
    "$BIN" --version
    "$BIN" --headless --path "$ROOT" --editor --import --quit 2>&1 | tee "$TEMP/import.log"
    "$BIN" --headless --path "$ROOT" --quit-after 120 res://main.tscn 2>&1 | tee "$TEMP/run.log"
    if grep -Ei 'SCRIPT ERROR|Parse Error|ERROR:' "$TEMP/import.log" "$TEMP/run.log"; then echo 'Reve os erros acima.' >&2; exit 1; fi
    echo 'OK: importação e arranque headless; não é um teste completo do gameplay.'
    ;;
  *) echo 'Uso: apply_mel_story.sh --check|--apply|--doctor|--smoke|--rollback' >&2; exit 2;;
esac
