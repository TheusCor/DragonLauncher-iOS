---
name: dragon-qa
description: "Execute testes de regressão e organize validação funcional, visual e no iPhone."
---

# Dragon Qa

Siga [AGENTS.md](../../../AGENTS.md) e [START_HERE.md](../../../START_HERE.md). Trabalhe em português brasileiro, com iPhone 15 como prioridade. Abra somente fontes pertinentes ao escopo autorizado.

## Procedimento

Selecione testes pelo impacto sem ocultar falhas ou remover cobertura. Em falha, colete o primeiro erro relevante e passos mínimos do comportamento. Use vídeo ou prévia como evidência visual, não como homologação. Agrupe o roteiro no iPhone.

## Entrega verificável

Por escopo, classifique passou, falhou ou não testado. Não inferir homologação de compilação.

## Performance P1

Na branch `experiment/dragon-performance`, siga [Dragon Performance](../../../docs/DRAGON_PERFORMANCE.md). Execute `bash scripts/dragon_qa.sh`. Verifique cenários estável e com pausas, o teste Foundation no macOS, regressões e, quando solicitado o pacote, os dois IPAs. Havendo falha, isole a causa, corrija dentro do escopo e repita. O artefato de testes pode existir mesmo quando a compilação falha.
