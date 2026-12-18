# Dragon Launcher — continuidade v3

## 18/12/2026 — Build 43 R27 corrigida

Branch alpha-v0.3-controls, código 8835c53449cbca2ad0f498ee117f5d0458bd86ab. [Alpha 50376619461](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50376619461) concluído com sucesso. 50 testes (12 C e 38 Python), Full e Slim verificados.

Alpha 50369995908 falhou no macOS por redefinição de M_PI no teste gait.c. Proteção #ifndef M_PI no commit 8835c53, mantendo -Werror e todas as verificações.

Preservado lote f64d2ba do Dot com arcos tangentes, planeio, fogo, toque, passada diagonal e inversão antes do retorno. Folhagens preservadas. Visita do lobo nativo por 18 s após 30–60 s de repouso do avatar. Emote e rastreamento interrompem a visita. JIT e jogo sem alteração.

Prévia isolada Dragon-Valley-R27.mp4 com trajetória nativa. Dragon-Walk.mp4 e Dragon-Walk.glb são protótipos separados da Biblioteca, com apoios fixos e passos na curva. O IPA usa o modelo nativo do Dot. Preservar crédito de Vincent Yanez, CC BY 4.0.

Última homologação explícita R7, R16 parcial. R24 parcial em 18/12. Gravação de 398 s com controle mostra Perfis em 10 s, Controles em 16 s, Studio em 34 s, Ajustes em 52 s, Home em 58 s, folha de skin em 64 s e DBC depois. Falta de retorno por toque relatada em teste separado. Não inferir estado térmico ou causa exata da pausa só pelo vídeo. R25 aguarda iPhone. R26 pendente no iPhone. R27 pendente no iPhone.

R19, R24, R25 e R26 com contratos da R27 passaram, inclusive compilando o teste com e sem M_PI pré-definido. Conferidos os MP4 e os 600 quadros de apoio do protótipo GLB. Não equivalem a validação nativa.

Recuperação R26 103b3bdd5f73e57cc133da3df993da397348ff37, Alpha 50335519559. Última homologação explícita R7, R24 parcial.

Validar R27 no iPhone 15 em uma sessão. Observar a passagem do dragão e tocar para acionar fogo, aguardar até 60 s sem interagir, conferir contato das patas, virada e desaparecimento após 18 s. Conferir emote e Reduzir Movimento, retorno por toque e B, DBC com JIT externo. A integração dos GLBs continua pendente.

Arquivos da R27 — .github/workflows/dragon-identity.yml, Natives/DragonValley.h, Natives/DragonCompanion.h, Natives/DragonLobby.h, tests/dragon_build43_r26_test.py

Protocolo econômico em AGENTS.md ativo. Preservar Continuity v3.

## 18/12/2026 — Experimento visual: terreno em chunks (branch separada)

Em `experiment/dragon-terrain-chunks` a partir de `58d712cfd04b9e77a21ad0b1b0454ffe608d84f2`. Não mesclado na Alpha. Na primeira exibição, a faixa inferior da arte sobe em 30 blocos reais de textura, do centro para as bordas; céu, voo e camadas separadas de folhas preservados. Faz fallback estático em Reduzir Movimento/Modo Pouca Energia e resolve sem reiniciar em redimensionamento ou interrupção. Sem mod, alteração no mundo do jogo ou render loop. Contratos locais C/Python passaram; execução Core Animation e iPhone 15 pendentes. Preserve o lote Alpha em andamento, compare o diff com HEAD antes da integração e não inicie build exclusiva para este experimento.
