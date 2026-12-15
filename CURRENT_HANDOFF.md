# Dragon Launcher — checkpoint atual (15/12/2026)

Leia [START_HERE.md](START_HERE.md) e [CURRENT_STATE.json](CURRENT_STATE.json) primeiro. Este arquivo é um resumo substituível; o histórico original permanece em HANDOFF.md e documentos complementares.

## Estado
- R10 corretiva: 93266a93cb7eb94e09a53fff97f1965edd7914c7; CI 49461776989 in_progress. R9 testada parcialmente e não homologada; ver seção R10 abaixo.
- Branch: alpha-v0.3-controls; código R9: 76619bc371caa9ab61b3088246138dbe84cdfa87.
- Última homologação relatada: Build 43 R7, 812194d08bee4b4f9fad10ba7051ccd6384215f8. Escopo observado: controles, transformação, teclado, favoritos e navegação; não comprova estabilidade prolongada ou FPS.
- R8 corrigida: 152fb66186564666915972f2649df3d56cbb9d63. CI 49453011163: completed/success na consulta. R8 anterior falhou teste de referência da classe removida (run 49449919768); não afirmar homologação física.
- R9 CI 49454880784: completed/success em 15/12/2026 03:45 UTC. IPAs Full/Slim verificados e publicados; teste físico pendente.
- Rollback conhecido R7; nunca reverter automaticamente.

## O que preservar
iPhone 15, iOS 27.2 no último ambiente registrado, sem jailbreak; controle Xbox Series X; identidade org.theuscor.dragonlauncher; base Amethyst-iOS; Java/Forge/JIT e dados existentes. Prioridades 1.7.10 DBC/JRMCore/JBRA e 1.20.1. HUD Studio já aprovado, não reformular. Joystick dinâmico, sprint dois toques/arrastes, gavetas, Smart HUD, perfis por contexto, zoom por pinça, menu de borda, Runtime, Gamepad Studio, camadas, Slot Mode, teclado compacto, favoritos e histórico devem ser preservados. Meta de 60 FPS é objetivo, não resultado medido.

## Escopo autorizado e implementado no código
- R8: uma tela de Studio, opções avançadas abaixo do diagrama, sem janela duplicada; X edita; cópia segura; comandos NONE aparecem.
- R9: grupos expansíveis por mod, favoritos, pesquisa por nome/ID/tecla, DBC dedicado permanece e também aparece em Mods; nomes amigáveis/traduções, ícones locais quando disponíveis; cache com leitura dos JARs fora da UI, sem escrever options.txt.
- Key Sync: novos vínculos por ID de função nas camadas e mapa base, ler modificadores Forge reconhecidos, NONE distinto de herança, rótulos autoName/customName; preservar mapas antigos. Exemplo LB+RB+direita aciona Ctrl+V se o mod registrou a combinação. Se ação vinculada sem tecla, não deve executar fallback.
- Teclado Dragon Atribuir: acesso manual, páginas de teclas, modificador opcional, mouse e NONE por Escape na captura; B cancela. Não pressupor detecção automática da GUI Java.
- Arquivos principais: Natives/LauncherPrefContCfgViewController.m, Natives/input/DragonModBindings.{h,m}, Natives/input/ControllerInput.m, Natives/SurfaceViewController.m, Natives/SurfaceViewController+Navigation.m, Natives/CMakeLists.txt, localizações pt-BR/en e tests/dragon_build43_r9_test.py; workflow Dragon Alpha.
- Limitações: parser TOML parcial, mod sem metadata/associação inequívoca vai para Outros, ícones não garantidos; renomear usa teclado iOS; combinações 1.7.10 dependem do mod. X-Ray real ainda precisa de teste. Nenhum resultado físico R8/R9 confirmado.

## Próxima ação exata
1. CI Alpha R9 concluída com sucesso; disponibilizar os artefatos abaixo e validar no iPhone. Consultar HEAD e Actions em novas retomadas.
2. Se falhou, ler log, reproduzir teste quando possível, corrigir incrementalmente sem perder regressões, publicar e registrar. Se sucesso, confirmar Full/Slim e expiração; enviar links.
3. Validar no iPhone: Studio único e rolagem; X edita; salvar cópia/cancelar; Fgt X-Ray NONE -> tecla -> nova tecla -> NONE; logo, nome, busca, favoritos, grupo recolhido em pack grande; combos na versão compatível; camada LB+RB+direita; herança vs NONE; renomear; teclado/chat/histórico/Slot Mode e DBC. Não enviar comando indevido ao Java. Verificar reconnect, teclas presas e estabilidade.
4. Investigar relato de aparelho muito quente e lag separadamente; testar mesma cena, aparelho frio, sem gravação/carga, 60 FPS, 4–6 chunks; coletar medições. Não alterar JVM/render/RAM sem evidência e autorização.
5. Somente após aprovação do proprietário: Build 44 minigames DBC Concentration e Air Boxing. Detector de conflitos, indicador Key Sync e diagnóstico térmico são sugestões/pendências, não funcionalidades concluídas.

## Referências
Detalhes e commits intermediários em HANDOFF.md, seção Build 43 R9; testes em REGRESSION_TESTS.md. Documentação de migração não é nova build. Se uma seção antiga apresentar outra versão como atual, usar este checkpoint e verificar GitHub.

## Build 43 R9 — CI Alpha concluída (15/12/2026)
Código 76619bc371caa9ab61b3088246138dbe84cdfa87; run 49454880784, job 152237259540, success às 03:45:24 UTC. Testes automatizados, compilação IPA, verificação de identidade e uploads concluídos. Artefatos verificados: DragonLauncher-v0.3.0-alpha-full: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/49454880784/artifacts/16841270685, 190208122 bytes, expira 2026-12-22T03:45:01Z, expired=false; DragonLauncher-v0.3.0-alpha-slim: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/49454880784/artifacts/16841150757, 34890474 bytes, expira 2026-12-22T03:45:14Z, expired=false. R8 também compilada; última homologação física permanece R7. Próxima etapa: testes no iPhone conforme checklist R9, sem declarar aprovação física antecipadamente.


## Build 43 R10 — correção após teste parcial da R9 (15/12/2026)
Proprietário não aprovou R9. Vídeo ScreenRecording_12-15-2026 01-03-01_1.mp4 (~5m54s), amostragem confirma menu Minecraft/X-Ray com LSHIFT em 00:32, alternância teclado/comandos e modo Atribuir em ~01:04 sem validação de atribuição bem-sucedida; relato de cortes horizontais, somente logo Mouse Tweaks apareceu e baixa qualidade, grupos/favoritos/pesquisa pouco claros. NONE e renomear não testados; desempenho térmico e precisão não avaliados, monitor térmico não implementado. Código R10 93266a93cb7eb94e09a53fff97f1965edd7914c7; CI 49461776989 in_progress/pendente; não declarar sucesso até verificar. Em menus Java com camadas ativas, LB/RB são adiados até soltura e ambos+Y abrem diretamente modo Atribuir, sem eventos de shoulder ao iniciar combo; shoulder isolado passa a ação de toque na soltura (trade-off: não mantém hold), R3 Shift permanece. Modo legado oculta modificador composto para evitar captura de Ctrl em vez da tecla, combinações manuais no Studio preservadas. UI picker usa largura segura, títulos em duas linhas, ajuda contextual, estrela visível e filtro favoritos, miniatura 144px e associação adicional por tradução exata de valor/namespace; ícones ausentes continuam fallback, não prometer 100%. Testar chord/cancelamento e teclado chat sem regressão, hold de shoulders em menus e captura de clique, todas as telas horizontais, mod X-Ray sem JAR inspecionado, nomes e NONE. Conceito visual ilustrativo solicitado pelo proprietário após commit R10, gerado no chat (referência visual, não captura nem design aprovado; paleta/ícone oficiais devem ser preservados). Aguardando opinião antes de novo redesenho. Monitor térmico/FPS pendente, não modificar Java/JIT/RAM sem evidência. Build44 após homologação. Rollback R7 permanece.
