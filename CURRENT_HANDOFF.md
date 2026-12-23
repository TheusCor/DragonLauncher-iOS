# Dragon Launcher — continuidade v3

Por orientação do proprietário em 20/12/2026, use sempre pelo menos um subagente em cada tarefa do Dragon Launcher. Nas tarefas pequenas, delegue uma verificação delimitada. Separe trabalhos independentes, evite análises duplicadas e mantenha a integração com o coordenador. Informe indisponibilidade ou falhas reais se não for possível executar um subagente.

## 23/12/2026 — P9 · Build 117

P9.1 adiciona limite térmico opcional de 45 ou 30 FPS com recuperação gradual. P9.2 reduz trabalho de log oculto, consultas de thread e gravações parciais sob calor. P9.3 inclui menu Xbox com A curto ou segurado, direcional, B e X. P9.4 amplia o cursor para 16 pt com opções de 12 e 20 pt, pulso e centro preservado. P9.5 inclui Estabilidade de quatro minutos, resumo de metas no app e análise das sequências de pausas e da CPU por faixa de duração.

Suíte local Linux aprovada, incluindo simulação de 6.000 quadros, relógio térmico, controle, cursor e regressões do analisador. A leitura de tempos parciais foi corrigida antes do envio. ASan e UBSan com LeakSanitizer desativado localmente. Laboratório C/Rust e Mesa, QA macOS, testes de regressão e IPA Full verificados no Actions. Sem medição de FPS ou autonomia da P9 no iPhone.

[Actions #117](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/51243857763), código 86861d15c1de989f4e703227018093bf4320fac9. Recuperação P8 (#116) em 11291838b04d84fea50cd5a2dc5ec72efb7b4c2c.

- [Dragon-Lab-P9](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/51243857763/artifacts/17626126195)
- [Dragon-QA-P9](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/51243857763/artifacts/17626116434)
- [DragonLauncher-P9-full](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/51243857763/artifacts/17625764167)

Manter o limite opcional desligado por padrão. Investigar as pausas concentradas no final, separar espera do limitador por quadro e trabalho da thread antes de recomendar ajustes.

Por decisão do proprietário em 23/12/2026, consolidar todas as subetapas de cada atualização em uma entrega Full, com subagentes, commits reversíveis, testes internos e um roteiro de validação física.

[Guia](docs/DRAGON_PERFORMANCE.md)

## 23/12/2026 — avaliação física P9

P9 (#117) com captura física completa no perfil Economia. Apenas a meta de CPU foi atingida. Predominou estado térmico sério, sem limite de FPS registrado. O perfil difere do ABBA da P8. Sem homologação geral. 

## 23/12/2026 — segunda captura P9

O proprietário confirmou que deixou a proteção desligada na primeira sessão. Segunda captura P9 com Economia e proteção ativa confirmada, em estado sério desde o início. A cadência e as pausas pioraram nesta sessão. A comparação não isola causalidade. Só a meta de CPU foi atingida. Sem homologação geral. 
