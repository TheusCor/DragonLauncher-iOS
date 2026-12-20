# Dragon Launcher — continuidade v3

## 20/12/2026 — Build 43 P1 · Dragon Performance

Branch experiment/dragon-performance, código 8be4cb3b656254025f74aea671ae66aafe407cdd. [Actions 50654667490](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50654667490) concluído com sucesso. [Guia do Codex e coleta](docs/DRAGON_PERFORMANCE.md).

Dragon QA executa os testes em push. Dragon Benchmark analisa intervalos entre retornos de swap. Dragon Profiler captura sessões opcionais de 2 ou 20 minutos. O analisador gera relatórios e compara amostras equivalentes. Mantidos o identificador org.theuscor.dragonlauncher e a interface DLW5. Sem troca de motor ou ajustes de JVM.

A última homologação física cobre a interface DLW5, código 3bb6b5ad74878224ac3d0227bb98cb39c33a9d88 (Actions #111). Recuperação em recovery/dlw5-interface em e5f7471167e5c49f392770808d3ad1577beb499c. Alpha R28 independente. P1 não homologada no aparelho. Nenhum ganho de FPS comprovado.

Dragon QA passou localmente com análise e comparação de relatórios, integração, cenários de cadência e pausas, perdas e reinício. C11, ASan e UBSan executados. LeakSanitizer desativado no ambiente local por restrição de ptrace. Sessão Objective-C com Foundation validada no macOS pelo Actions. O ensaio estável de 30 s simulados produziu 60 swaps/s e nenhuma pausa de 50 ms. O ensaio com travadas de 30 s simulados produziu 48 swaps/s e 30 intervalos de pelo menos 100 ms. Ambos sem perdas.

- [DragonLauncher-P1-full](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50654667490/artifacts/17378501306) · 197511032 bytes
- [DragonLauncher-P1-slim](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50654667490/artifacts/17378252790) · 42195129 bytes
- [Dragon-QA-P1](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50654667490/artifacts/17378140509) · 2074 bytes

Na branch experimental, envie “Execute Dragon QA na P1” em uma sessão do Codex. O Actions testa pushes. O pacote exige `[ipa]` no último commit de código ou disparo manual disponível. Sem agente permanente, coleta remota ou merge automático.

Analisar a primeira medição voluntária de dois minutos no iPhone 15. Verificar cobertura dos swaps, intervalos longos, CPU, memória e estado térmico. Isolar uma causa com reprodução controlada, corrigir dentro do escopo e comparar novamente. Manter Minecraft Rust como estudo separado.

Em um mundo já aberto, segure a linha Dragon Performance fora do interruptor, escolha Medir 2 minutos, feche o menu e jogue. Após o término, segure novamente e use Compartilhar último JSON. Verifique o arquivo fora do Git. Pausas do menu não devem contar como travadas. Se necessário, confira temperatura em uma sessão longa separada.

Arquivos de código, testes e workflows em CURRENT_STATE.json, campo changed_files. Índice parcial atualizado para o SHA da P1.
