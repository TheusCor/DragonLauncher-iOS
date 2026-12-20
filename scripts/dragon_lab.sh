#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
out="${1:-artifacts/dragon-qa}"
mkdir -p "$out"
cc="${CC:-cc}"
"$cc" -O2 -std=c11 -Wall -Wextra -Werror tests/dragon_lab.c -o "$work/lab"
{
    echo '# Dragon Lab · CPU do executor'
    echo
    printf '%s · %s\n\n' "$(uname -sm)" "$("$cc" --version | sed -n '1p')"
    echo 'Mediana de nove execuções por variante após aquecimento, com ordem alternada em C11. Os tempos são por lote e variam com o executor. O teste exige resultados e contagens equivalentes ao esperado, sem metas de tempo.'
    echo
    "$work/lab"
    echo
    echo 'Cada fluxo de estado processa 1.048.576 comandos simulados, com invalidação a cada 65.537. O segundo fluxo controla o custo do cache quando não há redundância. Os buffers são de uso imediato. O contador compara incrementos individuais e lotes de 64 em uma thread, com equivalência apenas no total final.'
    echo
    echo '## Experimento em Rust'
    echo
    if command -v rustc >/dev/null && rustc --version >"$work/version"; then
        rustc --edition=2021 -C opt-level=2 tests/dragon_lab.rs -o "$work/rust"
        "$work/rust" > "$work/result"
        "$work/lab" --reference > "$work/reference"
        sed -n '1p' "$work/result" > "$work/signature"
        diff -u "$work/reference" "$work/signature"
        echo "$(cat "$work/version") · assinaturas e contagens conferidas com C nos dois fluxos."
        echo
        sed -n '2p' "$work/result"
    else
        echo 'Sem compilador Rust disponível. Comparação não executada.'
    fi
    echo
    echo 'Estes ensaios isolam trabalho de CPU. Não executam OpenGL, Metal, JVM nem sincronização real da GPU. Os compiladores e a representação do estado diferem. Os tempos não estimam FPS no iPhone nem justificam substituir o motor.'
} > "$work/lab.md"
cp "$work/lab.md" "$out/lab.md"
cat "$out/lab.md"
