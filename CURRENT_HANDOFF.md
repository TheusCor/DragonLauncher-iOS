# Dragon Launcher — continuidade v3

Por orientação do proprietário em 20/12/2026, use sempre pelo menos um subagente em cada tarefa do Dragon Launcher. Nas tarefas pequenas, delegue uma verificação delimitada. Separe trabalhos independentes, evite análises duplicadas e mantenha a integração com o coordenador. Informe indisponibilidade ou falhas reais se não for possível executar um subagente.

## 20/12/2026 — Build 43 P4 · Lote P2–P4

Branch experiment/dragon-performance, código 0084462d8259fc88dfc64a864f4eac5b90704dd9. [Actions #115](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50690678363) concluído com sucesso. Ambos os jobs passaram. O pacote conserva org.theuscor.dragonlauncher.

P2 separa tempo na apresentação e fora dela, registra a rota gráfica e mede CPU, memória e chamadas GLES no laboratório. O leitor aceita relatórios de versões 1 e 2. P3 serializa somente registros novos, pausa o relógio de entrada quando a superfície sai de cena e evita atualizações redundantes de monitores. O menu lateral ganhou largura útil e oito linhas de 44 pt no tamanho do iPhone 15, com rolagem em telas pequenas. P4 investigou as rotas gráficas e comparou C e Rust sem substituir o cliente Java. Nenhum ajuste especulativo de heap, JIT ou renderizador.

Testes locais e CI passaram. O laboratório comparou C e Rust, buffers e contadores e conferiu 55.296 pixels RGBA em duas implementações GLES no llvmpipe. Na sessão Foundation, o resumo, a pausa, a exportação de 120 s simulados e o JSON incremental foram verificados. Em 40 lotes, 1.200 registros convertidos em vez de 24.600 contando repetições. O teste local adicional sob ASan e UBSan com um produtor e um leitor contabilizou 1.000.000 de chamadas incluindo perdas e não gerou falsos intervalos longos. LeakSanitizer local desativado. A geometria do menu foi testada em C, sem validação visual física da P4.

- [DragonLauncher-P4-slim](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50690678363/artifacts/17393240040) · 42201450 bytes
- [DragonLauncher-P4-full](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50690678363/artifacts/17392437548) · 197518464 bytes
- [Dragon-Lab-P4](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50690678363/artifacts/17391759064) · 1596 bytes
- [Dragon-QA-P4](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50690678363/artifacts/17391469342) · 2074 bytes

O proprietário homologou a fluidez da Home na P1.1 (#113). A P1.2 (#114) gerou um JSON físico válido em 1.7.10 com DBC, 10 chunks, sem carga nem gravação. Referência privada com predominância térmica séria. Não publicar o relatório. P4 (#115) com captura física válida em GL4ES e cobertura integral. Pausas longas concentradas fora de br_swap_buffers. Condições térmicas diferentes da P1.2 impedem atribuir ganho ao código. Menu e homologação geral pendentes. Alpha e referência DLW5 preservadas.

P5 — opção A. Investigar as pausas entre apresentações correlacionando JVM, terreno e chamadas gráficas. Preservar os ajustes atuais. Conferir o menu em paisagem na próxima validação consolidada.

[Guia](docs/DRAGON_PERFORMANCE.md) e [investigação de motores](docs/DRAGON_ENGINE_LAB.md). Recuperação pela P1.2 em 2a674fb328e6cd63b3b4c2c44f4bff603fc132e5 e interface homologada em e79d3beab99f1210f6fe98658032fd861bdf02c8. Arquivos alterados no campo changed_files de CURRENT_STATE.json.

## P5 — decisão de 20/12/2026

O proprietário escolheu A como padrão desejado para a P5. Priorizar fluidez, baixo aquecimento e autonomia com 10 chunks. Buscar 45 FPS sustentados como referência, sem impor teto. Avaliar frequência de pausas ≥ 50 e ≥ 100 ms e duração da maior pausa em condições comparáveis. Meta ainda sem validação física.

## Entrega conjunta P5–P8 — 20/12/2026

Aguardar a renovação do limite. Na retomada, consolidar P5 a P8 em uma única build de entrega, com um IPA e uma rodada de validação no iPhone. Manter a opção A. P5 cobre diagnóstico e otimizações reversíveis. P6 compara renderizadores compatíveis. P7 reúne perfis e ajustes adaptativos. P8 investiga Rust e a viabilidade de uma arquitetura híbrida, sem presumir troca de motor. Usar commits reversíveis e testes automatizados por etapa, preservar a suíte completa de regressão e a P4 (#115) para recuperação. Sem IPAs intermediários.
