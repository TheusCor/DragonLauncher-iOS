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
- Build 26 Fluid Glass, v0.3.0 Alpha.
- Último commit de código conhecido: 782b4b65e3f80fed946ff5117ab99976685f717a (Natives/CustomControlsViewController.m e AGENTS.md na revisão final).
- Branch alpha-v0.3-controls. Commits somente documentais posteriores não são nova build.
- CI Alpha sucesso: https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/48002038153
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
