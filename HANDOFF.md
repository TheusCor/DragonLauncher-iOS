# Ponto exato de retomada
Atualizado em 08/12/2026.

## Ler antes de trabalhar
1. AGENTS.md (histórico completo original e instruções).
2. PROJECT_CONTEXT.md (arquitetura, identidade e decisões).
3. CHANGELOG.md (evolução e evidências).
4. ROADMAP.md (pendências).
5. REGRESSION_TESTS.md (verificações).
6. Consultar HEAD atual de alpha-v0.3-controls, commits e Actions; se houver divergência, reconciliar antes de alterar.

## Estado atual
- Build 30 contextos e posições por perfil, v0.3.0 Alpha (CI aprovado; dispositivo pendente).
- Último baseline validado em CI antes da Build 28: f6602cd71636f74e5d76d15de2e265ad79f9832c (Build 27, CI 48011230899). Consulte HEAD da branch para SHA atual.
- Branch alpha-v0.3-controls. Commits somente documentais posteriores não são nova build.
- CI Alpha Build 27 sucesso: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/48011230899 (links abaixo são artefatos da Build 26).
- Full: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/48002038153/artifacts/16142331213
- Slim: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/48002038153/artifacts/16141554473
- Artefatos ZIP disponíveis na consulta de 08/12, expiração informada 15/12/2026; verificar novamente quando necessário.
- Rollback de código aprovado: Build 25 f69cf81, CI 47995026669. Não resetar branch nem apagar dados do iPhone; rollback apenas mediante necessidade e autorização.
- Proprietário confirmou funcionamento da Build 26 e enviou gravação de 31,2 s; editor/gavetas validados no escopo observado.

## Última tarefa de código
Gavetas exclusivas apenas no editor, estado transitório (não muda JSON/runtime); seleção de subbotão abre gaveta pai; sliders tamanho/opacidade ao vivo, proporção preservada e uma etapa undo por gesto; limitações antigas de tamanho para gavetas/subbotões; acabamento glass estático em toolbar/painel, ícones compactos, seleção vermelha; cache grade e evita layout redundante. Não altera joystick, runtime, Java, Forge, JIT nem aparência dos controles em gameplay.

## Última tarefa do chat
Criar sistema de continuidade no mesmo repositório. Não iniciar Build 27. Feedback recebido: funcionando. Aguardar próxima solicitação de desenvolvimento; coletar logs/vídeo se houver defeito. A recuperação não inclui transcrição integral do chat anterior nem todos os protótipos; usar registros técnicos, fonte e referências disponíveis.

## Modelo de atualização após cada etapa
- Data / responsável:
- Branch / SHA de código / build:
- Pedido e decisão do proprietário:
- Arquivos e alterações:
- CI / URL / artefatos:
- Teste iPhone (evidência, aprovado/pendente/falhou):
- Regressões e problemas conhecidos:
- Rollback conhecido:
- Próxima ação concreta:
- Referências visuais/protótipos e estado de aprovação:


## Validação em dispositivo — 08/12/2026, Build 26
Proprietário informou “Funcionando” e forneceu ScreenRecording_12-08-2026 04-19-29_1.mp4 (31,2 s, arquivo mantido no chat, não publicado no repositório). Amostras a cada 3 s mostram HUD Studio landscape com visual glass, painel à direita, seleção de Utilidades, Perfis rápidos e FORMAS, abertura/fechamento de gavetas, alternância entre filtros Jogo/Menu e retorno à área de controles. Estado das gavetas e interface validados no escopo observado; não há comprovação de todas as regressões, sliders em movimento, persistência após reinício, gameplay, JIT, FPS, temperatura ou estabilidade prolongada nesta gravação. CI 48002038153 já aprovado, código 782b4b6. Build 26 passa a ser referência aprovada pelo proprietário no escopo do editor demonstrado; Build 25 f69cf81 permanece rollback conhecido. Próxima ação: receber próxima solicitação do proprietário, preservar Build 26 e executar testes pertinentes; não iniciar Build 27 sem escopo definido.


## Build 27 — zoom por pinça (08/12/2026)
Pedido do proprietário: zoom com dois dedos no editor HUD e explicação de como criar/editar Smart HUD. Implementação delimitada: UIPinchGestureRecognizer no viewport, zoom contínuo 100–175% centrado no ponto móvel entre os dedos, pan incremental de dois dedos sem duplicar o deslocamento quando pinça está ativa, bloqueio durante arraste de controle/zona e modo de área segura/prévia, pan de zonas limitado a um dedo; atualizar apenas geometria/percentual durante gesto. Preservar botão de zoom, coordenadas lógicas, JSON, resolução, runtime, joystick e Smart HUD. Testes C de clamp e âncora adicionados; CI e teste físico pendentes. Rollback Build 26 código 782b4b6, aprovado no escopo do editor. Smart HUD atual: Mais > Smart HUD > criar DBC/genérico; primeira conversão gera cópia; selecionar botão e Mais > Smart HUD > modos permite fixar ou atribuir Combate/Exploração/Voo/Combate+Voo/todos; grupos e áreas protegidas editáveis; modos rápidos são fixos no código, criar/renomear modos arbitrários não implementado. Nenhuma alteração Smart nesta build. Próximo: verificar CI, disponibilizar IPA, testar pinça/arraste/área segura e preservação de layout no iPhone.


## Build 28 — edição de Perfis rápidos (08/12/2026)
Owner approved native implementation after interactive mockup: select Perfis rápidos in Smart HUD Studio and manage modes in Properties; per-control membership also directly accessible. Build 27 Alpha CI 48011230899 succeeded; pinch still needs device test. Build 28 retains pinch, base three modes (editable memberships, protected names/deletion), adds up to 13 custom modes with stable single-bit IDs 8–32768, create/rename/delete, native checklist of controls, multi-mode assignments and pinned controls; child assignment ensures parent drawer visible. Existing mask defaults remain 7; new mode membership explicit, pinned always visible; old layouts read without migration. Custom definitions in existing dragonSmartHUD config, masks in existing dragonModes, save only via normal Apply; undo grouping for membership/deletion, names use undo; runtime deferred menu uses actual definitions and original tracking/layout guards, resets to Combate on layout reload as before. New modes use generic sparkles icon (no icon picker or dedicated live mode preview in this iteration). English/PT-BR strings. Source changes require CI; C test legacy/custom mask and allocation added. Test create, select, edit, pin, drawer, rename/delete, undo/redo, save/reload, runtime menu, held/toggled inputs and pinch on iPhone. No changes to Java, JIT, Forge, joystick, signing, resolution, memory or approved visual structure. Rollback Build 27 f6602cd (CI passed, physical pending), Build 26 782b4b6 (owner approved editor). CI/device pending.


## Build 28 — CI concluído (08/12/2026)
Commit de código 07ce542cb21758ed3addd8e873e6d856d8a383a6, workflow Alpha 48013263511 concluído com sucesso. Full: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/48013263511/artifacts/16146578039 ; Slim: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/48013263511/artifacts/16146208866 . Artefatos disponíveis na consulta, expiração 15/12/2026. Proprietário disse 'Foi' após a compilação; não há confirmação inequívoca de instalação/teste físico da Build 28. Próximo: validar pinça, propriedades de Perfis rápidos, criação/edição e troca de modos no jogo, persistência e regressões. Não marcar teste físico aprovado sem confirmação. Build 26 permanece referência aprovada no dispositivo.


## Build 29 — Smart HUD Universal (08/12/2026)
Proprietário testou a edição da Build 28 e considerou complexa/fechada, reafirmou suporte a qualquer HUD, Vanilla e modpacks. Aprovou conceito ilustrativo e protótipo interativo. Na captura IMG_2013.webp, o botão de quatro quadradinhos abaixo da pomba à esquerda já é o seletor manual configurado; nunca duplicar, substituir símbolo ou mover esse botão. Build 29 preserva layout e seletor existente, usa painel nativo integrado de propriedades (lista, prévia ao tocar nome, ativar/desativar, lápis com nome/ícone/checklist em uma tela, mais para ordem/exclusão), até 16 IDs incluindo antigos, modelos opcionais Universal/Vanilla/Modpack/DBC, criação em branco, edição/exclusão de todos os modos e fallback Todos os controles. Sugestões adicionam modos sem apagar/mover botões ou inventar teclas; começam com controles existentes visíveis. Novo layout sem Smart pode criar cópia universal sem reorganizar comandos, adicionando seletor apenas se ausente e houver espaço. Seleção de exibição do botão em jogo/menu, com pelo menos um contexto; troca permanece manual. Config opcional universalModes mantém leitura de layouts Build 28, máscaras e customModes legados; não sobrescreve original na conversão. Recomendado exportar backup antes de editar; versões antigas não interpretam definições universais. CI C testa IDs, fallback, máscaras; falta teste UIKit e iPhone. Gatilhos automáticos por combate/Elytra/ferramentas/voo NÃO implementados; exigem integração específica e validação. Não declarar compatibilidade universal de execução de todos os mods; sistema de controles independente de modpack. Sem alteração do analógico, zoom, Java, JIT, Forge, assinatura ou geometria de layouts existentes. Rollback Build 28 07ce542 (CI aprovado; proprietário testou editor e pediu reformulação), Build 26 782b4b6 referência física anterior. Próximo: verificar CI, disponibilizar IPA, testar seletor antigo, painel, templates, criação/edição, exclusão, undo/redo, persistência, HUD vanilla e modpack.

Build 29 revisão: ampliar somente o inspetor de Perfis rápidos quando selecionado, preservando coordenadas do HUD e largura original para outros controles; reduzir margens dos nomes de modo e identificar botão de modelos; validar dados opcionais do modelo/ativação ao ler JSON. Este commit substitui a primeira compilação da Build 29. Teste visual no iPhone continua pendente.


## Build 29 — CI aprovado (08/12/2026)
Commit final de código 8f4b5a0a8d68fbb293b06c96cc99e60dfe12511e. Workflow Alpha 48020097029 concluído com sucesso. Full: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/48020097029/artifacts/16150245661 ; Slim: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/48020097029/artifacts/16148539037 . Artefatos verificados e disponíveis, expiram em 15/12/2026. Proprietário informou 'Foi' após a compilação; teste físico da Build 29 ainda não confirmado. Próximo: backup do HUD, instalação, seleção do botão existente abaixo da pomba, verificar lista integrada, criação/edição de modo, modelos opcionais, troca manual no jogo, persistência e regressões. Não afirmar suporte a gatilhos automáticos ou teste de todos os modpacks. Nenhuma alteração de código neste checkpoint.


## Build 30 — contextos e posições por perfil (08/12/2026)
Proprietário confirmou Build 29 funcionando e enviou ScreenRecording_12-08-2026 05-53-34_1.mp4 (34,4 s): editor com modos Avançado e Simples, painel integrado e seletor existente. Aprovada no escopo demonstrado. Pedido: perfis exclusivos do jogo/menu ou ambos, contexto individual dos controles e posições diferentes por perfil, mantendo troca manual. Build 30: cada modo tem scope 1/2/3 (antigos padrão jogo); menu e gameplay têm seleção independente em memória, escolher menu-only enquanto joga não troca o gameplay. Selecionar Todos restaura ambos. No editor, tocar nome seleciona perfil e filtro de contexto; arrastar botão normal ou gaveta FREE/subbotão FREE salva posição normalizada em dragonModePositions por ID, sem editar coordenadas base; opção restaurar posição; contexto individual em dragonModeContexts; modos menu-only incluem membros não fixados mesmo quando base era jogo; fixados respeitam contexto global salvo override; seletor sempre preservado. Tamanho/opacidade, atalhos e posições de analógico e gavetas direcionais continuam globais; modo de posição bloqueia arraste desses controles e resize handle/alterar área segura; slider de tamanho ainda global. Novos controles recebem bit do perfil ativo. Exclusão limpa overrides; undo/redo usa snapshots. Runtime preserva menu deferido/guardas UIKit, bloqueia mudança que afeta contexto ativo se input pressionado/toggle ativo. Posições normalizadas reaplicadas ao mudar contexto ou dimensão. Modos antigos sem scope continuam game-only e menus sem seleção ficam Todos, sem migração destrutiva. CI/teste físico pendentes. Testes C de flags/clamp; validar seleção cruzada, retorno jogo/menu, posições, undo/redo, backup/persistência, controles adicionados e gavetas, entradas. Rollback Build 29 8f4b5a0 (CI e aprovação no escopo relatado). Não alterar Java/JIT/Forge/analógico. Limitações: contextos e posições não alteram tamanho/teclas por perfil; não há gatilhos automáticos; seleção ativa não persiste após reiniciar.


## Build 30 — CI aprovado (08/12/2026)
Commit de código 5c1b8800299630e0ff2a525b3cce743a05fadee3. Workflow Alpha 48026540515 concluído com sucesso. Full: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/48026540515/artifacts/16153940081 ; Slim: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/48026540515/artifacts/16152698034 . Artefatos verificados, expiram em 15/12/2026. Proprietário informou 'Foi' após compilação, sem confirmação inequívoca de instalação/teste físico. Próximo: backup, instalação e teste de perfis exclusivos de menu/jogo, troca de contexto sem afetar o outro perfil, posições independentes, restauração base, visibilidade individual, novos controles, persistência e regressões. Build 29 permanece referência aprovada no dispositivo no escopo relatado. Nenhuma alteração de código neste checkpoint.
