# Roadmap
Legenda: aprovado em dispositivo / implementado com CI / planejado. Não confundir.

## Marcos alcançados
- Base independente v0.1: testada com DBC.
- Interface e identidade v0.2: visual aprovado Build 14.
- Analógico dinâmico: aprovado Build 19.
- Menu lateral/Runtime e multiplayer: teste registrado Build 22.
- HUD Studio e Smart HUD: referência aprovada Build 25; manter features e dados.
- Build 26: código e CI Alpha concluídos; proprietário confirmou funcionamento; editor/gavetas demonstrados em vídeo.

## Próxima etapa
Build 26: editor/gavetas demonstrados em vídeo e funcionamento confirmado pelo proprietário. Completar testes específicos de sliders, undo/redo, HUD, jogo e modos rápidos quando pertinentes. Definir próxima etapa conforme solicitação do proprietário. Não criar uma build apenas por trocar de chat.

## Pendências futuras (prioridade a confirmar pelo proprietário)
- Xbox Series X: suporte de gameplay/menu, cursor, reconexão, hold/release, conflito touch/teclado, preset DBC opcional e validação física.
- Importação direta JSON; arbitragem completa de entradas e bindings combinados; melhorias adicionais do HUD apenas após aprovação.
- Teclado/mouse, gerenciamento de instâncias, versões, modpacks/mods; Forge/Fabric e Java 8/17/21 conforme compatibilidade.
- Desempenho: medir FPS, RAM, temperatura, bateria, sessões prolongadas, JIT CodeCache/GL; estabilidade primeiro.
- Contas autorizadas, exportação/importação, logs e atualizações; consolidar beta, testes gerais, estável.


## Validação em dispositivo — 08/12/2026, Build 26
Proprietário informou “Funcionando” e forneceu ScreenRecording_12-08-2026 04-19-29_1.mp4 (31,2 s, arquivo mantido no chat, não publicado no repositório). Amostras a cada 3 s mostram HUD Studio landscape com visual glass, painel à direita, seleção de Utilidades, Perfis rápidos e FORMAS, abertura/fechamento de gavetas, alternância entre filtros Jogo/Menu e retorno à área de controles. Estado das gavetas e interface validados no escopo observado; não há comprovação de todas as regressões, sliders em movimento, persistência após reinício, gameplay, JIT, FPS, temperatura ou estabilidade prolongada nesta gravação. CI 48002038153 já aprovado, código 782b4b6. Build 26 passa a ser referência aprovada pelo proprietário no escopo do editor demonstrado; Build 25 f69cf81 permanece rollback conhecido. Próxima ação: receber próxima solicitação do proprietário, preservar Build 26 e executar testes pertinentes; não iniciar Build 27 sem escopo definido.
