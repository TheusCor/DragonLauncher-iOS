# Histórico de desenvolvimento
Registro consolidado em 08/12/2026 a partir de AGENTS.md. Para detalhes completos e correções intermediárias, consultar o histórico original em AGENTS.md e commits. Não inventar lacunas nas builds iniciais.

| Build | Alterações / decisões | Evidência |
|---|---|---|
| v0.1 Alpha | Identidade independente, instalação e execução DBC Java 8/Forge | e46c14d; dois mundos locais |
| 5 | Dashboard, perfil e navegação | CI e capturas iPhone |
| 6 | Corrige aba Settings, item duplicado, seleção e cards; central de controles | capturas; seletor de controles colapsado |
| 7 | Seletor touch/gamepad 44pt, títulos compactos | capturas confirmam abas |
| 8 | Traduções, linhas de valores, editores JVM/ambiente | capturas aprovadas; círculo JIT vazio |
| 9 | Remove spinner JIT inativo | 779b8a7, rollback |
| 10 | Liquid Glass, artwork voxel, gradiente vinho, fallback iOS antigo | implementação registrada |
| 11 | Seleção fluida/elástica das abas, Reduce Motion, atalhos glass | conceito Apple Games |
| 12 | Remove atalhos duplicados, carrossel maior, Modpacks no perfil, notícias | conceito aprovado |
| 13 | Três paisagens voxel 1000x540; carrossel 164pt | somente paisagens |
| 14 | Chevron expande Modpacks e configuração, recolhido por padrão | aprovado no iPhone; f8e0278 |
| 15 | Analógico flutuante opcional, oito direções, ajustes e cancelamentos | CI 47860315746 falhou CGPoint; corrigido CI 47862049325 |
| 16 | Editor HUD em lote: CRUD, undo/redo, snap, previews, exportação JSON, save atômico, override por perfil, chaves legadas | CI 47866864579; DBC/analógico funcionam, sprint falha |
| 17 | Thumb minimalista, rastro seis pontos, sprint por arrastes, janela 320ms | CI 47885771936; arrastes OK, toques ainda não |
| 18 | Segundo toque estacionário próximo, direção W virtual | CI 47892159938; dois toques andam sem sprint |
| 19 | Pulso W 90ms, intervalo neutro 90ms, W+Ctrl, cancelamentos | CI 47927961420; dois toques e dois arrastes correm, aprovado |
| 20 | HUD Studio minimalista e menu por borda, Runtime preservado | rejeição do conceito poluído incorporada |
| 21 | Canvas lógico, inspetor rápido, presets vanilla, DBC sem teclas inventadas | CI 47934587280 |
| 22 | Indicador oculto até gesto; editor sobre gameplay real | CI 47940240636; multiplayer testado; 38d1ac1 |
| 23 | Editor landscape 3 colunas, filtros editáveis, 4 slots de teclas | CI 47971952737; conceito aprovado com pedidos de refinamento |
| 24 | Smart HUD, modos rápidos, pin, zonas, agrupamento, glass estático | 08d5533; CI 47985308552; crash UIKit e arraste relatados |
| 25 | Duas colunas, prévia ampliada, zoom/pan, snap independente, fix crash _UIReparentingView isTracking | f69cf81; CI 47995026669; proprietário aprovou em vídeo |
| 26 | Gavetas fechadas inicialmente, uma aberta, seleção de filho abre pai, sliders ao vivo, glass estático e redução de atualizações de layout; revisão undo/redo, ações e destaque vermelho | 782b4b6; CI Alpha 48002038153 sucesso; proprietário informou funcionamento e vídeo valida editor/gavetas |

## Atualizações documentais
Sistema de continuidade: cinco arquivos Markdown e instrução de retomada em AGENTS.md. Não corresponde a Build 27 nem altera binário.
Para cada mudança futura acrescentar data, build, SHA, arquivos, motivo, CI/artefatos, teste real, falhas, decisão do proprietário e rollback. Não reescrever histórico; corrigir por entrada adicional.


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
