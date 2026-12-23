# Dragon Launcher — continuidade v3

Por orientação do proprietário em 20/12/2026, use sempre pelo menos um subagente em cada tarefa do Dragon Launcher. Nas tarefas pequenas, delegue uma verificação delimitada. Separe trabalhos independentes, evite análises duplicadas e mantenha a integração com o coordenador. Informe indisponibilidade ou falhas reais se não for possível executar um subagente.

## 23/12/2026 — P10 · Actions #120

Teste guiado de seis minutos no toque e Xbox. O painel orienta o jogador a ficar parado, girar a câmera, correr em terreno conhecido, explorar, retornar e usar habilidades. A sonda opcional vale para uma inicialização compatível do jogo em Java 8. A análise alinha amostras do cliente e do servidor integrado aos intervalos de pelo menos 50 ms e separa a espera medida do limitador. Nenhuma alteração no motor, heap, JIT, distância de renderização ou proteção do iOS.

QA Linux, regressão Build 43 R4, agente Java com alvo 8, ASan e UBSan aprovados. LeakSanitizer desligado no ensaio local. Simulação adicional com 360 janelas, 7.200 amostras e 10 intervalos lentos separou exploração e retorno. Também houve validação sem sonda e rejeição de espera incompatível. No Actions passou o laboratório C/Rust e Mesa. Etapa macOS sem IPA verificado. Estado registrado completed / failure. Sem medição física de desempenho da P10.

[Actions #120](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/51415555336), código 7e0feafd04256b615aa83d449d01cdb1ffc19793. Recuperação P9 (#117) em 86861d15c1de989f4e703227018093bf4320fac9.

A #118 parou no teste Objective-C por duas declarações de stamp. O commit bc95e08 usou probeStamp para o relógio da sonda. Também verificou que a análise exibe a espera do limitador sem amostras Java. A #119 teve dois cancelamentos antes do primeiro passo no macOS Intel (158849119467 e 158859658218). A #120 passou a macos-15 Apple Silicon com Zulu 8 para as ferramentas de build. Mesmo Xcode 26.3 e runtimes iOS, sem remover verificações. Na #120, a primeira tentativa de macOS (158870532872) terminou cancelada na fila sem passos nem log. Reexecutado somente esse job. A segunda tentativa (158881519347) também foi cancelada sem executar passos. O GitHub reportou erro interno, ausência de runner hospedado e restrição de capacidade no macOS ARM64. ID de correlação c176e084-7023-4839-90e6-1b174b7012f4. As quatro tentativas de #119 e #120 não chegaram a testar a correção do macOS. Quando houver capacidade, repetir apenas o job build da #120 no mesmo SHA e conferir os logs, o pacote e o digest antes do teste físico.

- [Dragon-Lab-P10](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/51415555336/artifacts/17695439763)

Retomar a execução macOS e verificar o pacote antes da entrega. No iPhone 15, coletar uma única sessão guiada de Minecraft 1.7.10 com Forge e DBC, 10 chunks, Economia, limite opcional desligado. Ativar a sonda pela opção de próxima partida e reiniciar o jogo pelo launcher. Analisar em privado a cobertura, temperatura, custo da espera, terreno e atividade Java. Não atribuir causa sem evidência.

Por decisão do proprietário em 23/12/2026, consolidar todas as subetapas de cada atualização em uma entrega Full, com subagentes, commits reversíveis, testes internos e um roteiro de validação física.

[Guia](docs/DRAGON_PERFORMANCE.md)

## Referência física P9

P9 (#117) com captura física completa no perfil Economia. Apenas a meta de CPU foi atingida. Predominou estado térmico sério, sem limite de FPS registrado. O perfil difere do ABBA da P8. Sem homologação geral. O proprietário confirmou que deixou a proteção desligada na primeira sessão. Segunda captura P9 com Economia e proteção ativa confirmada, em estado sério desde o início. A cadência e as pausas pioraram nesta sessão. A comparação não isola causalidade. Só a meta de CPU foi atingida. Sem homologação geral.
