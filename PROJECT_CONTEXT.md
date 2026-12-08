# Dragon Launcher iOS — contexto permanente
Atualizado: 08/12/2026. Idioma de trabalho: português brasileiro.

## Identidade e arquitetura
- Repositório: https://github.com/TheusCor/DragonLauncher-iOS
- Base: Amethyst-iOS. Preservar LICENSE e atribuição upstream.
- Bundle ID independente: org.theuscor.dragonlauncher. Preservar assinatura, caminhos de armazenamento, mundos, perfis, contas e controles.
- Dispositivo de referência: iPhone 15, iOS 27.2. Objetivo de 60 FPS estáveis, sem sacrificar temperatura, bateria e estabilidade. Não é uma medição comprovada.
- Branches: main (base Alpha inicial e46c14d); alpha-v0.2-ui (baseline visual aprovado f8e0278); alpha-v0.3-controls (desenvolvimento ativo).
- Natives/ e Amethyst.xcodeproj: interface UIKit, integração nativa e controles. JavaApp/: componente Java. tests/: testes C. branding/: recursos de identidade. scripts/ e .github/workflows/: compilação e verificação.
- Natives/CustomControlsViewController.m: editor HUD Studio, seleção, inspetor, gavetas, filtros e ferramentas. SurfaceViewController.m: contexto de jogo e entrada; conferir fonte antes de mudanças. Não inferir APIs nem caminhos não verificados.
- Workflow Dragon Launcher - v0.3.0 Alpha em .github/workflows/dragon-identity.yml; Xcode 26.3, Java 8, artefatos Full e Slim. Usar workflow independente, não confundir com Development build upstream.

## Compatibilidade
Teste registrado em 07/12: Java 8u472, Forge 1.7.10-10.13.4.1614, DBC 1.4.85, JRMCore 1.3.51, JBRA 1.6.52, 19 entradas Forge, dois mundos locais. Multiplayer testado na Build 22. Meta também Minecraft 1.20.1, Forge/Fabric, Java 17/21, mods de desempenho; não presumir suporte testado. Não alterar JVM, ABI, renderer, JIT, assinatura ou RAM em tarefas visuais.
GetMoreRam entitlement YES, heap 2692 MB e JIT mapping 128 MB foram observações de teste, não defaults recomendados. CodeCache, GL 1280 e aviso de layout antigo são problemas históricos, não assumir resolvidos.

## Design aprovado
Paleta #141414, #222222, #D91620, #E4C29F, #F5F5F5. Ícone original vermelho/dourado aprovado: reutilizar recurso original, nunca substituir silenciosamente. Liquid Glass inspirado no Apple Games, seleção elástica com Reduce Motion, paisagens voxel originais, carrossel e perfil expansível. UIKit primeiro; evitar efeitos pesados em gameplay.
HUD Studio atual: referência Build 25, duas colunas sem sidebar esquerda permanente, prévia grande, propriedades à direita/recolhíveis, barra compacta e rodapé com grade, snap, limites, zoom e área segura/tela total; dentro do jogo preservar mundo real e escala. Build 26 acrescenta glass estático reflexivo, seleção vermelha e gavetas exclusivas no editor. Não retornar ao conceito de três colunas da Build 23 sem autorização.
Analógico aprovado Build 19: flutuante minimalista, rastro de seis pontos, WASD digital, corrida por dois toques ou dois arrastes. Toque único sem movimento perceptível foi aceito. Preservar.
Menu lateral: gesto de borda direita, indicador oculto até gesto, acesso Runtime preservado, sem redimensionar ou pausar automaticamente o jogo.
Smart HUD: referência DBC1.json, perfis Voo/Exploração/Combate, atalhos vanilla fixados, comandos existentes preservados, metadados v8, zonas percentuais, agrupamento e exclusividade opcional; não sobrescrever original na primeira cópia.

## Referências de protótipos e vídeos
Representações interativas devem preceder mudanças visuais grandes, quando solicitadas ou necessárias. Registrar conceito, build/commit, comportamento demonstrado, aprovação e link/caminho disponível. Não confundir mockup com UI nativa nem substituir layout aprovado por cenário genérico. Referência de vídeo: ScreenRecording_12-08-2026 03-10-27_1(1).mp4 (~181 s), Build 25, commit f69cf81, fornecido pelo proprietário no chat. O vídeo e o código das demos antigas não foram importados para o GitHub; não alegar acesso integral. Se necessário, pedir somente a referência específica que faltar, após buscar histórico e arquivos.
Registro visual e feedback detalhados: AGENTS.md (histórico original preservado). Próximo protótipo deve seguir Build 25/26, não reconstruir do zero.


## Validação em dispositivo — 08/12/2026, Build 26
Proprietário informou “Funcionando” e forneceu ScreenRecording_12-08-2026 04-19-29_1.mp4 (31,2 s, arquivo mantido no chat, não publicado no repositório). Amostras a cada 3 s mostram HUD Studio landscape com visual glass, painel à direita, seleção de Utilidades, Perfis rápidos e FORMAS, abertura/fechamento de gavetas, alternância entre filtros Jogo/Menu e retorno à área de controles. Estado das gavetas e interface validados no escopo observado; não há comprovação de todas as regressões, sliders em movimento, persistência após reinício, gameplay, JIT, FPS, temperatura ou estabilidade prolongada nesta gravação. CI 48002038153 já aprovado, código 782b4b6. Build 26 passa a ser referência aprovada pelo proprietário no escopo do editor demonstrado; Build 25 f69cf81 permanece rollback conhecido. Próxima ação: receber próxima solicitação do proprietário, preservar Build 26 e executar testes pertinentes; não iniciar Build 27 sem escopo definido.


## Build 27 — zoom por pinça (08/12/2026)
Pedido do proprietário: zoom com dois dedos no editor HUD e explicação de como criar/editar Smart HUD. Implementação delimitada: UIPinchGestureRecognizer no viewport, zoom contínuo 100–175% centrado no ponto móvel entre os dedos, pan incremental de dois dedos sem duplicar o deslocamento quando pinça está ativa, bloqueio durante arraste de controle/zona e modo de área segura/prévia, pan de zonas limitado a um dedo; atualizar apenas geometria/percentual durante gesto. Preservar botão de zoom, coordenadas lógicas, JSON, resolução, runtime, joystick e Smart HUD. Testes C de clamp e âncora adicionados; CI e teste físico pendentes. Rollback Build 26 código 782b4b6, aprovado no escopo do editor. Smart HUD atual: Mais > Smart HUD > criar DBC/genérico; primeira conversão gera cópia; selecionar botão e Mais > Smart HUD > modos permite fixar ou atribuir Combate/Exploração/Voo/Combate+Voo/todos; grupos e áreas protegidas editáveis; modos rápidos são fixos no código, criar/renomear modos arbitrários não implementado. Nenhuma alteração Smart nesta build. Próximo: verificar CI, disponibilizar IPA, testar pinça/arraste/área segura e preservação de layout no iPhone.
