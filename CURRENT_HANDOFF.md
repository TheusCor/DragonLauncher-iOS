# Dragon Launcher — continuidade v3

## 18/12/2026 — Dragon Living World DLW2

Retomado no Dot após o chat separado atingir o limite. A arte e a integração nativas existentes foram reaproveitadas, sem reimplementar ou iniciar segunda compilação. Branch `experiment/dragon-living-world`; código `6567068f9bb36302ab2327995b577f78643b7ab5` (visual de `2e049c4`). Alpha/R28, logo, interface, avatar, folhagens e animações foram preservados. Montanhas nevadas recortadas, copas voxel em camadas, rio em degraus, cor/iluminação mais vivas e entrada sincronizada com a tela inicial. Botão de paisagem inclui Rever montagem do vale. A prévia MP4/HTML é uma representação, não captura do iPhone.

C11 local passou (90 chunks, 51.840 triângulos de terreno, 106 árvores e 864 blocos de neve); também passaram os contratos locais de entrada, camadas, energia e pausa. [CI DLW2](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50402205075) passou pelos testes e estava compilando ao registrar. [DLW1 anterior](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50399569342) só serve como recuperação: CI e artefatos verificados, sem homologação física.

Primeira validação do DLW2 no iPhone 15: abrir a tela inicial, tocar em Fundo e paisagem → Rever montagem do vale, conferir montanhas antes do primeiro plano, legibilidade e enquadramento; observar fluidez/temperatura sem confundir com teste de laboratório. Cachorro fica para depois da atualização do fundo. Não promover para Alpha sem decisão do proprietário.

## 18/12/2026 — Dragon Living World, experimento DLW1

Branch separada sobre Alpha/R28 em `9364a8fe4e551d26793543f50da02f555a8de6c4`. O vídeo do Obsidian foi usado só para entender a direção de entrada: montanhas de trás primeiro, interface imóvel, nenhum recurso importado. O mundo agora usa malha voxel própria de 90 chunks 8×8, deslocamento vertical easeOutCubic, vegetação, rio, névoa, nuvens, luz e uma câmera suave. A malha do menu não inicia Java nem depende da renderização do Minecraft. SceneKit nativo usa Metal, com fallback para a paisagem clássica se Metal não estiver disponível.

Botão de paisagem abre Fundo (Dinâmico, Estático, Desativado ou Clássico), Qualidade (Econômica, Equilibrada ou Alta) e Ambiente (Dia, Pôr do sol, Noite ou Automático, incluindo amanhecer). Logo, personagem, dragão, cachorro, lobo, folhagem em primeiro plano e controles preservados. Downloads, segundo plano e Reduzir Movimento interrompem o movimento; térmico/Modo Pouca Energia limitam o custo. Qualidade ajusta escala e FPS-alvo; sombras só na Alta. Malha por chunk com vegetação agrupada; LOD explícito e instancing GPU não implementados, aguardam perfil no dispositivo.

Validação local: teste C11 da topologia, direção e curva de entrada, câmera, rio e limites da malha; regressões de R26/R27/R28; prévia renderizada da própria malha, não uma captura de SceneKit. Um workflow exclusivo DLW1 para iOS, com bundle, URL, serviço de chaveiro e caminho de fallback separados da Alpha. Sem homologação em iPhone, FPS/temperatura não medidos. Antes de promoção: verificar artefatos, enquadramento vertical/horizontal, menus, modos, pausa e retomada no iPhone 15.

## 18/12/2026 — Build 43 R28

Branch alpha-v0.3-controls, código 60a102882b3e39e156cb25eaccccddf58fdff8ed. [Alpha 50392478248](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50392478248) concluído com sucesso. Full e Slim verificados pelo workflow.

Interface em pausa por decisão do proprietário. R28 integra malha, atlas e movimento do Dragon-Wolf-Run.glb em 14 peças e 89 planos do Core Animation. Lobo de Vincent Yanez, CC BY 4.0. Entrada em corrida, frenagem, orelhas independentes, cauda, focinho e olhares do avatar. Mantida visita de 18 s após 30–60 s de repouso, com saída gradual. Skin dinâmica com pálpebras na face, junções ajustadas e correção da orientação inferior. Sem alteração no jogo ou JIT.

R18 a R26 passaram localmente, incluindo os testes R27 e R28 de trajetória, apoio, textura e ciclo de visita. Seis poses reconstruídas dos dados nativos. Falta conferir no aparelho.

Uma sessão no iPhone 15. Girar a cabeça em diagonal e observar olhos, queixo e bordas com a skin usada no relato. Aguardar 60 s sem interagir, verificar corrida, parada, patas, orelhas e saída. Conferir interrupção por emote e Reduzir Movimento. Manter interface em pausa e aguardar novo pedido.

Recuperação R27 8835c53449cbca2ad0f498ee117f5d0458bd86ab, Alpha 50376619461. Última homologação explícita R7, R16 e R24 parciais. Preservar as pendências de controle, DBC e retorno ao launcher.

Arquivos da R28 — Natives/DragonWolf.inc, Natives/DragonLobby.h, Natives/DragonCompanion.h, tests/dragon_build43_r26_test.py, .github/workflows/dragon-identity.yml. Índice atualizado.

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
