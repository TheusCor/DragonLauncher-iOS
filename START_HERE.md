# Dragon Launcher — comece aqui (protocolo de continuidade v3)

## Rota atual de desempenho

Esta cópia pertence a `experiment/dragon-performance`. A Alpha segue em `alpha-v0.3-controls`. A referência de interface é `recovery/dlw5-interface`. Confira a branch antes de escrever. O [guia Dragon Performance](docs/DRAGON_PERFORMANCE.md) explica o fluxo do Codex, os limites do CI e a coleta no iPhone.

Este é o ponto de entrada obrigatório para novo chat, Codex ou outro ambiente autorizado. O repositório é TheusCor/DragonLauncher-iOS. Não reiniciar o projeto nem criar uma build pela simples troca de chat.

## 1. Recuperação em ordem

1. Consultar a branch ativa `experiment/dragon-performance` e seu HEAD pelo GitHub. Ler [CURRENT_STATE.json](CURRENT_STATE.json) e [CURRENT_HANDOFF.md](CURRENT_HANDOFF.md) **na mesma revisão**. Os SHAs de código podem ser anteriores a commits documentais; comparar diferenças antes de concluir que o estado está obsoleto.
2. Consultar Actions da branch e conferir SHA, revisão e workflow Dragon Launcher Alpha (`.github/workflows/dragon-identity.yml`), não confundir com Development build. Estado JSON é fotografia da consulta, nunca informação em tempo real.
3. Ler regras [AGENTS.md](AGENTS.md) e contexto [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md). Em [HANDOFF.md](HANDOFF.md), [CHANGELOG.md](CHANGELOG.md), [ROADMAP.md](ROADMAP.md) e [REGRESSION_TESTS.md](REGRESSION_TESTS.md), priorizar as seções da revisão vigente e expandir o histórico conforme a tarefa. Usar leitura por intervalos quando o arquivo for longo; não presumir que saída truncada contém todo o conteúdo.
4. Conferir arquivos fonte e testes pertinentes antes de modificar; se falha CI, ler log do job e localizar causa real. Não confiar apenas em texto de handoff quando divergir do código.
5. Responder em português brasileiro com revisão atual, estado do CI, última versão aprovada pelo proprietário, limitações e próximo passo. Se não houver acesso GitHub, dizer isso e pedir os arquivos ou acesso; não fabricar dados.

## 2. Hierarquia de fontes

- HEAD e código: implementação real.
- Actions e artefatos do SHA correto: compilação e downloads.
- Teste no iPhone e relato explícito do proprietário: homologação, limitada ao que foi testado.
- CURRENT_STATE e CURRENT_HANDOFF: orientação de retomada e decisões recentes.
- AGENTS e demais registros históricos: regras, decisões, evidências e contexto anterior. Se uma decisão nova substitui uma antiga, preservar ambas com data e referência.

## 3. Checkpoint obrigatório

Após cada implementação, decisão aprovada, falha/correção CI, resultado de build, teste físico ou pedido de transferência: atualizar CURRENT_STATE.json e CURRENT_HANDOFF.md; registrar detalhes em HANDOFF.md e arquivos históricos pertinentes. Não anexar sucessivamente texto ao resumo atual: substituir apenas o estado atual, mantendo histórico nos documentos antigos e commits.

Campos mínimos: revisão, branch, SHA de código, ID/URL do CI, status observado e data, último teste físico (escopo e evidência), pendência exata, arquivos alterados, decisões preservadas, rollback e próxima ação autorizada. Nunca marcar teste físico aprovado com base em CI. Se o chat terminar inesperadamente, recuperar pelo HEAD e Actions; não depender de memória de conversa.

Commits documentais: [skip ci] quando apropriado, sem alterar versão. Commits de código: executar CI. Atualizar branch sem force, com SHA esperado; se houver divergência, reler antes de publicar. Não enviar segredos, vídeos privados, mundos, credenciais ou logs pessoais.

## 4. Mensagem para abrir outro chat

```text
Continue o Dragon Launcher exatamente de onde paramos.
Repositório: TheusCor/DragonLauncher-iOS.
Branch ativa: experiment/dragon-performance.
Leia START_HERE.md e siga o protocolo de continuidade.
Confira CURRENT_STATE.json, CURRENT_HANDOFF.md, HEAD e GitHub Actions.
Preserve as decisões aprovadas e retome a próxima ação registrada.
Não reinicie o projeto nem crie uma nova build só pela troca de chat.
```

A troca de chat não é automática; esta mensagem aciona a retomada. As conversas antigas e os vídeos não são copiados integralmente para o GitHub; as referências e decisões técnicas relevantes ficam registradas.

## 5. Economia de contexto e retomada (v3, 17/12/2026)

- Na retomada, seguir §§1–3. Ler no AGENTS as regras gerais e as seções aplicáveis. Para históricos extensos, buscar primeiro títulos e ler só os blocos relevantes. Durante a mesma tarefa, reutilizar leituras do mesmo SHA. Se HEAD mudar, comparar e atualizar o que mudou.
- Para localizar métodos Objective-C, filtrar [.ai/CODE_INDEX.json](.ai/CODE_INDEX.json) por tópico ou prefixo do seletor. Cada par contém linha inicial e nome curto. Cobertura parcial dos sete módulos nativos da R16, apenas assinaturas de uma linha com abertura de corpo. Nomes podem se repetir. Exemplo na raiz:

  `python3 .ai/index.py dragonPresentGamepadKeyboard`
- O índice é pista. Comparar code_sha com o código vigente. Se o arquivo mudou, buscar o símbolo novamente na fonte. Sem resultado, pesquisar diretamente em todo o código pertinente. Conferir chamadas, dependências, efeitos colaterais e testes. Expandir a leitura sempre que necessário. Em um checkpoint após um commit de código, regenerar com árvore limpa dos módulos indexados: `python3 .ai/index.py --refresh`. Revisar o diff antes de publicar. Sem execução automática.
- Priorizar diff e primeiro erro causal com contexto. Ampliar logs se houver falhas independentes. Não cortar testes, validação de segurança ou requisitos para economizar tokens. Não copiar segredos. Resumir mudanças, evidências e pendências sem reproduzir logs inteiros.
- Quando o usuário escrever **RETOMAR LEVE**, preservar pedidos novos, registrar pendências e decisões ainda não salvas conforme §3, sem commit vazio. Recuperar pelo GitHub e continuar a ação autorizada. Se depender de teste físico, fornecer o roteiro e aguardar o relato. Se o checkpoint falhar, informar e entregar um resumo portátil. A frase é uma convenção textual, sem efeito sobre histórico, limites ou cota. Usá-la antes do limite ou em outro chat do projeto.
