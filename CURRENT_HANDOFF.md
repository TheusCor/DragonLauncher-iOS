# Dragon Launcher — continuidade v3

## 20/12/2026 — Build 43 P1.2 · Intervalo de voo e resumo do teste em partida

Branch experiment/dragon-performance, código 2a674fb328e6cd63b3b4c2c44f4bff603fc132e5. [Actions #114](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50683918519) concluído com sucesso. IPAs Full e Slim verificados pelo workflow.

O proprietário confirmou em 20/12/2026 que a correção do fundo funcionou no iPhone e homologou a fluidez da Home na P1.1 (#113). A aprovação não abrange o desempenho em partida. Recuperação pelo código e79d3beab99f1210f6fe98658032fd861bdf02c8 ou pelo checkpoint 01cd4061d7edcce3161e779db2ee4e02a76d4099. A referência visual DLW5 segue em recovery/dlw5-interface. A captura e a exportação da P1.2 foram observadas em uso real. A interface da P1.2 e o desempenho em partida ainda não foram homologados.

A abertura mantém o crescimento com fade e o relógio sincronizado da P1.1. Removidos o gesto de dois toques para reiniciar o terreno e a chamada do dragão ao tocar no céu vazio. O toque sobre o dragão visível ainda ativa o fogo. A cada 60 s de animação ativa, são 14 s de voo e 46 s de intervalo. A retomada do terreno não reinicia o ciclo de voo.

A medição voluntária de 2 ou 20 minutos já existia na P1.1. Na P1.2 a linha Dragon Performance informa o tempo restante. Depois da gravação final, segure a linha e use Ver resultado ou Compartilhar último JSON. O resumo mostra FPS estimados pelas chamadas de swap, maior intervalo, pausas de 50 e 100 ms, pico de memória, CPU e pior estado térmico. Indica cobertura incompleta e diferencia falta de dados de zero FPS. Cálculo fora da interface e sem envio automático. Os atalhos valem para o teste salvo na sessão atual até iniciar outro. Gravações anteriores continuam em DragonReports no app Arquivos.

Novos testes identificaram o gesto antigo e a ausência do resumo antes das mudanças. Passaram Dragon QA, verificações Python locais, C11 com ASan e UBSan (LeakSanitizer local desativado), mundo, voo, temporização, skins e retomada. O ensaio de 180 s contou três voos. No macOS, a sessão de 120 s simulou 7.200 swaps, excluiu uma pausa no menu e validou o encerramento automático, o resumo e o JSON final. A suíte de regressão passou no Actions. Não há medição física de FPS ou ganho de desempenho.

- [DragonLauncher-P1.2-full](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50683918519/artifacts/17390146793) · 197516587 bytes
- [DragonLauncher-P1.2-slim](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50683918519/artifacts/17390107709) · 42199809 bytes
- [Dragon-QA-P1.2](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50683918519/artifacts/17388758993) · 2074 bytes

## 20/12/2026 — P1.2 · Primeira captura em partida

Primeira captura física de gameplay P1.2 recebida em privado e validada pelo analisador. Todas as janelas contêm intervalos e nenhuma perda foi sinalizada. A cadência ficou abaixo da meta mesmo nas janelas sem pausas longas. Houve também travadas pontuais. O estado térmico sério predominou, sem evidência suficiente para atribuir a causa ao calor, à JVM, aos mods ou à GPU. A versão do jogo, o percurso e a configuração não constam do formato. Os dados do aparelho permanecem fora do repositório.

O analisador da revisão testada aceitou o arquivo. A suíte local Dragon QA passou novamente. A comparação entre trechos da sessão é descritiva, sem atribuição causal.

Cenário informado pelo proprietário para a primeira captura da P1.2 — Minecraft 1.7.10 com Dragon Block C, distância de renderização de 10 chunks, sem carregar o iPhone e sem gravar a tela. Essas condições vêm do relato, não do JSON. Não inferir a versão da JVM, o renderizador ou a lista completa de mods. A configuração isolada não identifica a causa das quedas.

Repetir uma captura de 2 minutos na P1.2 com o aparelho inicialmente frio, mantendo 10 chunks, o mesmo mundo, percurso, mods e opções, sem carga nem gravação. Comparar cadência, pausas e evolução térmica. Se necessário, isolar depois a distância de renderização em condições térmicas equivalentes. Manter JVM, JIT, heap e renderizador até haver evidência reproduzível. Sem nova build para esta análise.

Arquivos de código e testes — Natives/DragonFlight.h, Natives/DragonLivingWorld.h, Natives/LauncherProfilesViewController.m, Natives/SurfaceViewController.m, Natives/SurfaceViewController.h, Natives/SurfaceViewController+Navigation.m, Natives/DragonProfiler.h, tests/dragon_profiler_test.m, tests/dragon_profiler_wiring_test.py, tests/dragon_living_world_test.c, tests/dragon_living_world_test.py, tests/dragon_build43_r4_test.py, .github/workflows/dragon-identity.yml.
