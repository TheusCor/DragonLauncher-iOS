# Testes de regressão
Checklist de trabalho, não declaração de aprovação. Cada execução deve registrar build, SHA, ambiente, evidência e resultado. Não marcar como aprovado sem executar.

## Automatizados existentes
- tests/dragon_movement_test.c: direções, sprint, sequência W/neutral/W+Ctrl e cancelamento.
- tests/dragon_smart_geometry_test.c: geometria e posicionamento Smart.
- tests/dragon_studio_geometry_test.c: geometria, arraste, clamp, visibilidade de gaveta e proporção; confirmar casos no código.
- Workflow Dragon Alpha: compilação, testes C e verificação de IPA conforme workflow real. Não usar CI como substituto de teste UIKit/iPhone.

## Teste manual Build 26 (pendente)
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
Build 19: sprint por dois toques e dois arrastes aprovado. Build 22: multiplayer e menu de borda testados. Build 25: editor, controles e gameplay aprovados em vídeo de ~181 s, sem crash observado na amostra. Build 26: CI Alpha 48002038153 sucesso; checklist físico ainda pendente.
