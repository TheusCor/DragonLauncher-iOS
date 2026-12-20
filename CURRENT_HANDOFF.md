# Dragon Launcher — continuidade v3

## 20/12/2026 — Build 43 P1.1 · Fluidez do fundo da Home

Branch experiment/dragon-performance, código e79d3beab99f1210f6fe98658032fd861bdf02c8. [Actions #113](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50667901816) concluído com sucesso. IPAs Full e Slim verificados pelo workflow.

O proprietário relatou travadas no fundo da P1 (#112). A Home tinha o mesmo código da DLW5. Um NSTimer alterava o mundo independentemente da renderização contínua do SceneKit. Isso permite que um quadro se repita ou seja pulado. A coleta de gameplay exige ativação na partida e não é iniciada pela Home. A causa exata no iPhone ainda requer confirmação.

A P1.1 usa CADisplayLink e o instante previsto de apresentação. O SceneKit redesenha sob demanda. O relógio ignora marcas repetidas, limita saltos e é invalidado ao sair. As 106 árvores usam pontos de apoio fixos e os 90 setores de terreno só recebem atualizações de escala e posição quando necessário. Preservados crescimento com fade, vento, iluminação, skin, personagem, lobo, dragão, limites de energia, proteção térmica e identificador org.theuscor.dragonlauncher. Sem mudança na JVM, JIT, heap ou no renderizador do jogo.

O teste novo identificou o temporizador antigo antes do ajuste. Após a correção passaram Dragon QA, verificações locais em Python, C11 com ASan e UBSan (LeakSanitizer local desativado), mundo, voo, skins, temporização e retomada. O teste C simula 10, 20, 30 e 60 Hz. Em duas aberturas a 30 Hz o número de pares de escritas de escala e posição passou de 19.980 para 7.818 com a mesma altura em cada instante. O teste não mede FPS ou tempo de GPU. O GitHub executou Dragon QA no macOS e a suíte de regressão antes da compilação.

- [DragonLauncher-P1.1-full](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50667901816/artifacts/17383745644) · 197512169 bytes
- [Dragon-QA-P1.1](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50667901816/artifacts/17383172023) · 2074 bytes
- [DragonLauncher-P1.1-slim](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50667901816/artifacts/17382738920) · 42195564 bytes

Última interface homologada pelo proprietário em 20/12/2026 na DLW5, código 3bb6b5ad74878224ac3d0227bb98cb39c33a9d88 (#111). Recuperação em recovery/dlw5-interface, SHA e5f7471167e5c49f392770808d3ad1577beb499c. P1.1 aguarda validação física. Alpha preservada.

Conferir no iPhone 15 a abertura, a fluidez durante uma passagem do dragão e o retorno à Home após alternar de app. A captura de dois minutos do Dragon Performance mede apenas a partida. Se persistir a travada da Home, isolar a etapa e a condição térmica com evidência da Home antes de alterar os limites. Manter a frente de Minecraft Rust separada.

Arquivos alterados no commit de código — .github/workflows/dragon-identity.yml, Natives/DragonHomePacing.h, Natives/DragonLivingWorld.h, scripts/dragon_qa.sh, tests/dragon_build43_r4_test.py, tests/dragon_home_pacing_test.c, tests/dragon_home_pacing_test.py.
