# Testes de regressão
Checklist de trabalho, não declaração de aprovação. Cada execução deve registrar build, SHA, ambiente, evidência e resultado. Não marcar como aprovado sem executar.

## Automatizados existentes
- tests/dragon_movement_test.c: direções, sprint, sequência W/neutral/W+Ctrl e cancelamento.
- tests/dragon_smart_geometry_test.c: geometria e posicionamento Smart.
- tests/dragon_studio_geometry_test.c: geometria, arraste, clamp, visibilidade de gaveta e proporção; confirmar casos no código.
- Workflow Dragon Alpha: compilação, testes C e verificação de IPA conforme workflow real. Não usar CI como substituto de teste UIKit/iPhone.

## Teste manual Build 26 (parcialmente validado; manter checklist para cobertura completa)
- [ ] Atualizar app mantendo bundle ID e dados; abrir perfil/layout existente, sem perder mundos/contas/configurações.
- [ ] No editor, todas as gavetas começam fechadas; abrir A, abrir B fecha A, tocar B fecha B; selecionar filho pela lista abre seu pai.
- [ ] Undo/redo não reabre gavetas indevidas; destaque vermelho ativo legível; ações do inspetor sem sobreposição.
- [ ] Slider tamanho em botão normal atualiza durante arraste, preserva proporção; opacidade atualiza ao vivo; uma ação undo por gesto; gavetas/subbotões mantêm restrição antiga de tamanho.
- [ ] Grade, snap, limites, área segura/tela total independentes; arraste livre e com snap sem travar; zoom/pan; painel recolhível; canvas grande; Apply/save/reopen preserva posição e layout.
- [ ] Filtros Todos/Jogo/Menu, 4 slots de teclas, ações editar/duplicar/remover; exportar JSON e seleção por perfil; layout original preservado ao criar Smart copy.
- [ ] Dentro do jogo: gesto de borda direita revela menu; indicador some após fechar; Runtime acessível; sem pausa/redimensionamento automático; fundo vivo e escala correta.
- [ ] Smart HUD alterna Voo/Exploração/Combate repetidamente, mantém fixados, não crasha _UIReparentingView isTracking; testa botões mantidos, toggles, drawers, áreas protegidas e agrupamento.
- [ ] Analógico: um arraste anda, dois arrastes e dois toques correm (tecla sprint Left Ctrl); soltar/cancelar limpa W/A/S/D e Ctrl; toque isolado sem movimento perceptível é aceito. Câmera simultânea, menu, hotbar, interrupção e hardware.
- [ ] DBC 1.7.10/Forge/Java 8/JIT: carregar mundo local e multiplayer, comandos do mod, sem regressão de entrada ou persistência.
- [ ] Medir fluidez, FPS, memória, temperatura e sessão prolongada em condições registradas; não prometer 60 FPS sem medição.

## Evidências anteriores
Build 19: sprint por dois toques e dois arrastes aprovado. Build 22: multiplayer e menu de borda testados. Build 25: editor, controles e gameplay aprovados em vídeo de ~181 s, sem crash observado na amostra. Build 26: CI Alpha 48002038153 sucesso; proprietário confirmou funcionamento; vídeo demonstra editor e gavetas, demais casos do checklist não comprovados.


## Validação em dispositivo — 08/12/2026, Build 26
Proprietário informou “Funcionando” e forneceu ScreenRecording_12-08-2026 04-19-29_1.mp4 (31,2 s, arquivo mantido no chat, não publicado no repositório). Amostras a cada 3 s mostram HUD Studio landscape com visual glass, painel à direita, seleção de Utilidades, Perfis rápidos e FORMAS, abertura/fechamento de gavetas, alternância entre filtros Jogo/Menu e retorno à área de controles. Estado das gavetas e interface validados no escopo observado; não há comprovação de todas as regressões, sliders em movimento, persistência após reinício, gameplay, JIT, FPS, temperatura ou estabilidade prolongada nesta gravação. CI 48002038153 já aprovado, código 782b4b6. Build 26 passa a ser referência aprovada pelo proprietário no escopo do editor demonstrado; Build 25 f69cf81 permanece rollback conhecido. Próxima ação: receber próxima solicitação do proprietário, preservar Build 26 e executar testes pertinentes; não iniciar Build 27 sem escopo definido.


## Build 27 — zoom por pinça (08/12/2026)
Pedido do proprietário: zoom com dois dedos no editor HUD e explicação de como criar/editar Smart HUD. Implementação delimitada: UIPinchGestureRecognizer no viewport, zoom contínuo 100–175% centrado no ponto móvel entre os dedos, pan incremental de dois dedos sem duplicar o deslocamento quando pinça está ativa, bloqueio durante arraste de controle/zona e modo de área segura/prévia, pan de zonas limitado a um dedo; atualizar apenas geometria/percentual durante gesto. Preservar botão de zoom, coordenadas lógicas, JSON, resolução, runtime, joystick e Smart HUD. Testes C de clamp e âncora adicionados; CI e teste físico pendentes. Rollback Build 26 código 782b4b6, aprovado no escopo do editor. Smart HUD atual: Mais > Smart HUD > criar DBC/genérico; primeira conversão gera cópia; selecionar botão e Mais > Smart HUD > modos permite fixar ou atribuir Combate/Exploração/Voo/Combate+Voo/todos; grupos e áreas protegidas editáveis; modos rápidos são fixos no código, criar/renomear modos arbitrários não implementado. Nenhuma alteração Smart nesta build. Próximo: verificar CI, disponibilizar IPA, testar pinça/arraste/área segura e preservação de layout no iPhone.


## Build 28 — edição de Perfis rápidos (08/12/2026)
Owner approved native implementation after interactive mockup: select Perfis rápidos in Smart HUD Studio and manage modes in Properties; per-control membership also directly accessible. Build 27 Alpha CI 48011230899 succeeded; pinch still needs device test. Build 28 retains pinch, base three modes (editable memberships, protected names/deletion), adds up to 13 custom modes with stable single-bit IDs 8–32768, create/rename/delete, native checklist of controls, multi-mode assignments and pinned controls; child assignment ensures parent drawer visible. Existing mask defaults remain 7; new mode membership explicit, pinned always visible; old layouts read without migration. Custom definitions in existing dragonSmartHUD config, masks in existing dragonModes, save only via normal Apply; undo grouping for membership/deletion, names use undo; runtime deferred menu uses actual definitions and original tracking/layout guards, resets to Combate on layout reload as before. New modes use generic sparkles icon (no icon picker or dedicated live mode preview in this iteration). English/PT-BR strings. Source changes require CI; C test legacy/custom mask and allocation added. Test create, select, edit, pin, drawer, rename/delete, undo/redo, save/reload, runtime menu, held/toggled inputs and pinch on iPhone. No changes to Java, JIT, Forge, joystick, signing, resolution, memory or approved visual structure. Rollback Build 27 f6602cd (CI passed, physical pending), Build 26 782b4b6 (owner approved editor). CI/device pending.


## Build 28 — CI concluído (08/12/2026)
Commit de código 07ce542cb21758ed3addd8e873e6d856d8a383a6, workflow Alpha 48013263511 concluído com sucesso. Full: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/48013263511/artifacts/16146578039 ; Slim: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/48013263511/artifacts/16146208866 . Artefatos disponíveis na consulta, expiração 15/12/2026. Proprietário disse 'Foi' após a compilação; não há confirmação inequívoca de instalação/teste físico da Build 28. Próximo: validar pinça, propriedades de Perfis rápidos, criação/edição e troca de modos no jogo, persistência e regressões. Não marcar teste físico aprovado sem confirmação. Build 26 permanece referência aprovada no dispositivo.
