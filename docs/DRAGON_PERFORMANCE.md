# P10 · Investigação das travadas

## Uma rodada no iPhone 15

1. Atualize com o IPA Full verificado por cima do app existente, mantendo a conta de assinatura. Abra o Minecraft 1.7.10 com Forge e DBC, Java 8, 10 chunks e a mesma configuração gráfica da P9.
2. No menu lateral do jogo, segure **A** sobre **Dragon Performance** por meio segundo ou mantenha o dedo na linha, fora do interruptor. Abra **Monitor e consumo**. Use **Economia**, deixe **Limite térmico 45/30** desligado para esta rodada e ative **Sonda Java 8 · próxima partida**.
3. Salve e saia normalmente do jogo. Inicie o Minecraft pelo launcher de novo. Reabrir só o mundo não reinicia o Java. A opção é consumida uma vez. A indicação **Sonda solicitada nesta partida** confirma o pedido de inicialização. Confira a presença de amostras no JSON.
4. Entre no mesmo mundo perto de uma área ainda não explorada. Espere estabilizar. Evite carregar o celular ou gravar a tela durante a coleta. Em **Dragon Performance**, escolha **Teste guiado · 6 min**. Feche o menu e siga a contagem na tela. Interrompa se o iOS emitir um alerta térmico.
5. Após salvar, abra **Dragon Performance → Compartilhar JSON** e envie o arquivo em privado.

| Minuto | O que fazer |
|---|---|
| 1 | Fique parado sem mexer na câmera. |
| 2 | Gire a câmera sem andar. |
| 3 | Corra por um caminho conhecido. |
| 4 | Continue em direção a uma área nova. |
| 5 | Volte pelo mesmo caminho em velocidade parecida. |
| 6 | Use habilidades DBC ou ações típicas da partida. |

O relógio pausa quando o launcher suspende a coleta. Se não alcançar uma região nova, avise junto com o JSON. O guia registra a instrução exibida, sem ler coordenadas nem confirmar quais chunks são inéditos. Sem a sonda, o relatório nativo ainda funciona.

## Análise privada

```sh
python3 scripts/dragon_report.py /tmp/atual.json
python3 scripts/dragon_guided.py /tmp/atual.json
python3 scripts/dragon_correlate.py /tmp/atual.json
```

Verifique perdas, temperatura, cobertura das pilhas e quantas pausas de pelo menos 50 ms tiveram amostras. Compare principalmente as etapas 3, 4 e 5. Verifique as proporções de carregamento, geração e reconstrução dentro e fora das pausas no cliente e no servidor integrado. A volta pode ocorrer com o aparelho mais quente. Uma coincidência não comprova a causa.

- O campo `events[].paced_ms` indica a espera medida do limitador dentro de `outside_ms`, incluindo atraso de agendamento. Nulo indica medição indisponível. Não some CPU da thread, apresentação e espera como tempos independentes.
- O agente Java 8 opcional não reescreve classes. Na coleta guiada tenta amostrar a cerca de 20 Hz, com recuo quando o custo cresce. O arquivo temporário comporta aproximadamente 4 MiB. Guarda números sem nomes das pilhas. O leitor separa segmentos e rejeita desvio de relógio acima de 100 ms.
- Heap Java difere da memória total do processo. Os contadores de GC são acumulados, podem estar indisponíveis e não localizam pausas individuais. Chamadas LWJGL não medem tempo de GPU. A amostragem pode afetar a cadência e perder trabalho breve ou de outras threads. Ausência de amostras significa atividade desconhecida.
- Para regressões, execute `bash scripts/dragon_qa.sh` e `bash scripts/dragon_probe.sh`. O CI deve validar a sessão Objective-C no macOS, o agente no JDK 8 e a inclusão do JAR idêntico no IPA antes da entrega.

---

## P9 · Estabilidade, controle e cursor

## Uma rodada no iPhone 15

Atualize o Dragon Launcher por cima do app existente com a mesma conta de assinatura. Não apague a instalação. Abra Minecraft 1.7.10 com DBC no mesmo mundo, mantendo 10 chunks. Fora do carregador, evite gravação de tela. Se surgir aviso de temperatura do iOS, interrompa a partida e deixe o aparelho esfriar.

1. Abra o menu lateral. Na linha **Dragon Performance**, A curto alterna o painel e A segurado por aproximadamente meio segundo abre as ações. Também funciona com toque longo na linha, fora do interruptor. Use o direcional para cima ou baixo e A para confirmar. B volta e X exibe o resultado no menu de desempenho ou na linha principal.
2. Escolha **Cursor** para experimentar 12, 16 ou 20 pt. O padrão é 16 pt. O centro continua sendo o ponto de clique. Confira o inventário, depois volte à partida. O pulso de clique respeita Reduzir Movimento.
3. Em **Monitor e consumo**, mantenha o perfil Adaptativo. Para avaliar a proteção experimental, ative **Limite térmico 45/30**. Volte com B e escolha **Estabilidade · 4 min**. Se usar toque, feche o menu para iniciar. Jogue sem abrir menus, em um percurso conhecido de cerca de um minuto repetido quatro vezes.
4. Ao finalizar, selecione **Dragon Performance** e pressione X. Use **Compartilhar JSON** para enviar em privado. A folha de compartilhamento do iOS pode exigir toque.

A opção Comparar monitor da P8 continua disponível e desativa a limitação durante o ensaio ABBA. O teste Estabilidade mede uma única configuração. As duas sessões não são comparações pareadas.

## Funcionamento

- O limite é opcional e inicia desligado. Ligado, aplica um intervalo mínimo aproximado de 22,22 ms em estado sério e 33,33 ms em crítico. Não adiciona atraso se o quadro já consumiu o orçamento. Não altera entrada, heap, JIT, mods, distância de renderização, motor ou proteções do iOS. O sistema pode reduzir mais a frequência.
- A política lê o estado térmico aproximadamente uma vez por segundo durante o jogo. Para relaxar o limite, exige dez leituras consecutivas em estados mais frios. O tempo extra pode aumentar a latência de entrada. Desative a opção para voltar à cadência do jogo. Se o monitor estiver visível, uma seta mostra o limite ativo.
- O log preserva as mensagens recebidas. Com o painel oculto, adia o trabalho da tabela até a reabertura. Durante medições sob calor sério ou crítico, o salvamento parcial passa de 30 para 60 janelas. Pausar ou concluir ainda solicita gravação. Se o processo for encerrado à força, o trecho mais recente pode faltar.
- O formato 3 mantém os registros P8 e adiciona cap_fps e paced_ms. O primeiro representa o limite ao fechar a janela e o segundo mede a espera acumulada, inclusive eventual atraso do escalonador. Uma janela de transição pode misturar regimes. O tempo de espera contabilizado fora da apresentação pode incluir a própria limitação.

## Análise privada

Execute `python3 scripts/dragon_stability.py /tmp/atual.json` para conferir as metas de uma sessão completa de quatro minutos. Taxa estimada de pelo menos 45 chamadas de apresentação por segundo, menos de 100 pausas de 50 ms ou mais, pior intervalo abaixo de 150 ms e CPU média do processo abaixo de 125%. O resumo também apresenta a fração de CPU da thread nas pausas. O restante não identifica sozinho GC, GPU, chunks ou mods.

Para observações realmente equivalentes há `--baseline /tmp/p8.json --equivalent`. Confirme rota, perfil, aparelho, percurso, mods, energia e ambiente. Não use essa opção para comparar o novo teste de estabilidade com ABBA. Uma captura sem a mesma configuração serve para referência histórica. Não publicar relatórios privados.

## Histórico

## Dragon Performance P5–P8

## Validação consolidada no iPhone 15

Atualize por cima do Dragon Launcher com o mesmo identificador e a mesma assinatura. Preserve os dados. Use o mundo e o conjunto de mods habituais no Minecraft 1.7.10 com DBC, 10 chunks, aparelho frio, sem cabo ou gravação. Evite gerar terreno pela primeira vez no percurso de referência.

1. Confira as oito linhas do menu lateral em paisagem. Segure **Dragon Performance** fora do interruptor e escolha **Comparar monitor · 4 min**.
2. Feche o menu e repita um circuito semelhante de um minuto quatro vezes. A ordem automática é Padrão P4, Economia, Economia e Padrão P4. O tempo de menu não conta. O perfil salvo volta ao final.
3. Segure a linha novamente e confira o resultado. Compartilhe o último JSON em privado. O arquivo inclui os blocos e os intervalos. Não envie credenciais, mundos nem logs completos.

O teste compara a atualização dos indicadores dentro desta versão. Não alterna o executável, motor ou coleta. O rótulo P4 identifica a cadência antiga do monitor. O resumo recusa comparar duração insuficiente, cobertura parcial, perdas ou estado térmico variável ou sério. Percurso diferente também invalida conclusões. Quatro minutos não estabelecem autonomia nem estabilidade prolongada.

## P5 — pausas individuais

O formato 3 inclui perfil, bloco (0 para medição simples), segmento de jogo e até 32 pausas por janela. Cada pausa de pelo menos 50 ms traz fim relativo à origem monotônica da sessão, duração, parcela dentro e fora da apresentação e CPU da thread de swap quando mensurável. O relógio relativo inclui menus entre segmentos. Nenhum intervalo atravessa uma retomada. Detalhes excedentes ficam em events_dropped e os totais são mantidos. CPU da thread não isola GC, trabalho do jogo ou tempo de GPU.

- `python3 scripts/dragon_report.py captura.json` lê formatos 1 a 3.
- `python3 scripts/dragon_correlate.py captura.json` mostra a cronologia. Para traços externos opcionais use `--markers eventos.csv` com cabeçalho `kind,start_ms,end_ms` e classe gc, chunk, mod ou driver. Tempos em ms relativos ao início da sessão.
- `--gc jvm.log --origin-uptime-ms N` requer uptime da JVM em ms no instante em que a sessão foi iniciada. Aceita resumos de pausa em linha única dos formatos Java 8 e unificado. Sem relógio alinhado, omita esse argumento. O app não ativa logging da JVM nem injeta marcadores em mods. Coincidências não estabelecem causa.

## P6 — rotas gráficas

`python3 scripts/dragon_engines.py --equivalent a1.json b1.json b2.json a2.json` aceita duas rotas em ordem ABBA somente com medições independentes de duração, versão, perfil fixo e condições compatíveis. Confirme manualmente o mesmo cenário antes de usar a opção. Não é preciso executar esta série na primeira rodada. A inicialização da ponte informa a rota, não comprova compatibilidade de todos os mods. O ensaio Mesa fora da tela é um controle do laboratório. Não classifica GL4ES, MobileGlues, ANGLE ou Zink no iPhone.

## P7 — Monitor e consumo

Segure Dragon Performance e escolha o perfil fora da medição. Adaptativo usa alvo de 30 Hz no desenho do monitor do controle e 15 Hz com pouca energia ou estado térmico sério/crítico. Economia usa 15 Hz. Padrão P4 acompanha a tela. Em 15 Hz o painel de desempenho atualiza a cada duas janelas. A coleta durante o teste permanece aproximadamente uma vez por segundo. Controle, giroscópio, jogo, JVM, distância de renderização e limite de FPS não são modificados.

## P8 — fronteira C e Rust

`bash scripts/dragon_hybrid.sh` testa a mesma série sintética nas duas implementações quando há rustc. O laboratório do Actions exige esse compilador. `bash scripts/dragon_hybrid.sh --replay captura.json` processa até 8192 eventos completos e identifica pausas em sequência no mesmo segmento separadas por até 250 ms. A versão Rust roda no laboratório. O IPA mantém a rota Java. Só considerar migração depois de medir o componente real no dispositivo e conferir compatibilidade e custo de integração.

## Referência histórica P4

As instruções abaixo descrevem a etapa anterior. Para esta rodada use o roteiro consolidado acima.


## Entrega consolidada P2–P4

O objetivo é localizar as pausas no fluxo real, eliminar trabalho desnecessário do launcher e comparar alternativas em ensaios reproduzíveis. Não há novo motor nem promessa de FPS. O código da partida continua usando o caminho Java configurado pelo proprietário. A [investigação de motores](DRAGON_ENGINE_LAB.md) descreve as rotas e os resultados.

### Um único roteiro no iPhone 15

1. Faça uma atualização no mesmo aplicativo. Verifique o menu lateral em paisagem. As oito opções devem caber na área segura. O cabeçalho decorativo aparece somente quando há espaço. Em telas menores, a lista rola. Verifique se o título e o subtítulo de Dragon Performance estão visíveis.
2. No mesmo mundo de Minecraft 1.7.10 com Dragon Block C e 10 chunks, comece com o aparelho frio, fora do carregador e sem gravação de tela. Mantenha o mesmo conjunto de mods e as outras opções. Use o mesmo percurso da P1.2 se possível.
3. Segure a linha Dragon Performance, fora do interruptor, e escolha **Medir 2 minutos**. Feche o menu e jogue. O toque simples continua alternando a leitura do monitor. A coleta não envia dados automaticamente.
4. Após salvar, segure a linha e escolha **Ver resultado** ou **Compartilhar último JSON**. Envie só o JSON em privado. A opção de 20 minutos permanece disponível para uma investigação posterior. Não é preciso executar os dois testes.

O relatório P1.2 tem estado térmico sério na maior parte da sessão. Se as condições forem diferentes, classifique o novo relatório como referência e não atribua a diferença inteira à atualização.

### P2 · Medição

O JSON de versão 2 identifica a rota selecionada na inicialização da ponte. O analisador aceita também a versão 1. Versão do jogo, conta, mods e posição não são coletados. Não há rastreamento contínuo fora das sessões voluntárias.

| Campo por janela | Leitura |
| --- | --- |
| split_count | Intervalos completos em que entrada e saída se ordenam após a saída anterior. O primeiro retorno de cada retomada inicia uma nova referência. |
| present_ms | Soma do tempo dentro de br_swap_buffers, incluindo sincronização, execução e eventuais esperas nessa chamada. |
| outside_ms | Soma do tempo do retorno anterior até a entrada atual. Pode incluir CPU, driver, esperas, Java, processamento de mundo e outras tarefas. |
| max_present_ms, max_outside_ms | Piores componentes individuais. Podem ocorrer em intervalos diferentes, portanto não some esses dois máximos. |
| present_stalls | Chamadas que sozinhas duraram pelo menos 50 ms no conjunto de intervalos decompostos. |

Use as somas divididas pela soma de split_count. Compare a cobertura com intervals e verifique dropped. Intervalos sobrepostos não recebem decomposição, e a contagem de swaps se mantém separada. O resumo do app sinaliza perdas ou janelas sem intervalos. Se houver sobreposição de chamadas, confira a cobertura da decomposição no relatório detalhado, pois o resumo do app não sinaliza essa condição separadamente. Uma pausa ou troca de sessão reinicia a referência. Não interpretar o tempo de apresentação como tempo da GPU. Em versão 1 os componentes ficam indisponíveis.

### P3 · Mudanças no app

- A superfície mantém uma referência ao CADisplayLink, suspende-o quando sai de cena e invalida-o ao ser liberada. Mantida a frequência de entrada configurada. Os monitores evitam atualizações redundantes quando estão desligados e escondidos.
- O gravador serializa apenas novas amostras a cada checkpoint, em uma fila separada. Cada gravação ainda substitui o documento completo de modo atômico. Isso reduz o processamento de JSON, não elimina cópias ou gravações. Uma nova captura recebe outro buffer.
- Em 40 lotes de 30 amostras, o algoritmo anterior convertia 24.600 registros contando as repetições. O novo converte 1.200. O teste de Foundation compara o JSON lido de cada lote com o conteúdo esperado. Esse número não mede tempo de CPU, FPS nem consumo de bateria.

## Home

A abertura mantém o crescimento com fade e o relógio sincronizado da P1.1. Removidos o gesto de dois toques para reiniciar o terreno e a chamada do dragão ao tocar no céu vazio. O toque sobre o dragão visível ainda ativa o fogo. A cada 60 s de animação ativa, são 14 s de voo e 46 s de intervalo. A retomada do terreno não reinicia o ciclo de voo.

## Resultado da partida

A medição voluntária de 2 ou 20 minutos já existia na P1.1. Na P1.2 a linha Dragon Performance informa o tempo restante. Depois da gravação final, segure a linha e use Ver resultado ou Compartilhar último JSON. O resumo mostra FPS estimados pelas chamadas de swap, maior intervalo, pausas de 50 e 100 ms, pico de memória, CPU e pior estado térmico. Indica cobertura incompleta e diferencia falta de dados de zero FPS. Cálculo fora da interface e sem envio automático. Os atalhos valem para o teste salvo na sessão atual até iniciar outro. Gravações anteriores continuam em DragonReports no app Arquivos.

## Escopo do diagnóstico

O proprietário coordena e homologa. Uma tarefa do Codex conduz a investigação, os testes, a correção autorizada e a verificação da entrega. O GitHub Actions automatiza os testes a cada envio. Ele não inicia uma conversa com o Codex nem tem permissão para escrever código. Não há um agente permanente, chaves de API ou envio automático de dados do aparelho.

## Entrada para o Codex

Selecione TheusCor/DragonLauncher-iOS na branch `experiment/dragon-performance`. A referência visual homologada está em `recovery/dlw5-interface`. Confira `AGENTS.md`, `START_HERE.md` e os dois arquivos CURRENT na revisão efetiva. Um pedido suficiente para uma sessão é

> Execute Dragon QA na P4. Confira os últimos resultados do Actions e os relatórios disponíveis. Reproduza e corrija as falhas dentro do escopo. Teste novamente e só entregue o lote depois de conferir o CI. Preserve a interface homologada. Informe o que falta medir no aparelho.

Com um relatório em anexo, indique o percurso e a versão do Minecraft se souber. A equipe faz a análise técnica. O arquivo contém números e identificadores do formato, cenário, origem, renderizador e revisão do pacote. Preserve também o SHA do código e a execução do Actions para distinguir reconstruções.

## Ciclo de trabalho

1. **Dragon Core** confere a revisão e fixa o problema reproduzível. Compare o código efetivo com o último SHA aprovado para o mesmo escopo. Trabalhe apenas nos arquivos pertinentes. Use agentes em paralelo quando houver tarefas independentes.
2. **Dragon QA** executa `bash scripts/dragon_qa.sh`. Em uma cópia completa do projeto, são necessários Bash, um compilador C11 com ASan/UBSan e Python 3. No macOS com Xcode, o mesmo comando testa também a sessão Objective-C com Foundation. No Linux esse teste nativo fica para o Actions. Relatórios sintéticos em `artifacts/dragon-qa/`. Não inclua a pasta no Git.
3. **Dragon Boost** compara as amostras. **Dragon Engine** rastreia a rota de execução no código. Com falha de compilação, leia o primeiro erro causal e identifique a etapa. Com queda de desempenho, transforme a hipótese em teste controlado antes de mudar parâmetros.
4. **Dragon Forge** corrige a causa reproduzida. Inclua teste que falhe antes e passe depois. **Dragon Sentinel** revisa concorrência, impacto com coleta desligada, compatibilidade e privacidade quando houver risco. Não desabilite testes, aumente tolerâncias ou descarte amostras para obter sucesso.
5. **Dragon Build** acompanha o Actions até o final, vincula os resultados ao SHA e verifica os arquivos. Se falhar, reproduza, corrija e repita dentro da sessão. Separe problemas de infraestrutura de defeitos do app. Sem evidência suficiente, registre o bloqueio. Nunca faça merge automático na Alpha.
6. **Dragon Memory** atualiza a continuidade na mesma branch, com referências de recuperação. Entregue ao proprietário o resultado, evidência, limitações e, se necessário, um único roteiro físico.

## O que o GitHub executa

O workflow `.github/workflows/dragon-identity.yml` roda Dragon QA antes das dependências pesadas e preserva a suíte completa anterior, inclusive DLW e skins. Um erro interrompe a execução. A etapa inicial publica os cenários sintéticos em JSON e Markdown no artefato Dragon-QA-P4 e no resumo do Actions. A publicação desse artefato não comprova que a compilação posterior passou.

| Gatilho na branch de desempenho | Resultado |
| --- | --- |
| Push de código comum | QA, relatório sintético e regressões. Sem empacotar IPA. |
| Push com `[ipa]` na mensagem do último commit | Mesma suíte, compilação Xcode e verificação das variantes Full e Slim. |
| Disparo manual do workflow nesta branch, quando disponível no GitHub | Mesmo fluxo completo. |
| Documentação com `[skip ci]` | Sem recompilação. |

Um push comum sem IPA não valida a compilação de UIKit. Consolide uma versão com `[ipa]` antes de entregar modificações nativas. Preserve os gatilhos, convenções de revisão e testes das demais branches. O job laboratory publica Dragon-Lab-P4 com os testes de CPU, Rust e OpenGL ES no Linux. Exija o sucesso de ambos os jobs. O workflow Development é separado.

## Medição física opcional

1. No iPhone 15, entre em um mundo. No menu lateral do jogo, mantenha o dedo sobre **Dragon Performance**, fora do interruptor. O toque comum continua controlando o monitor antigo.
2. Selecione **Medir 2 minutos** para a primeira captura ou **Medir 20 minutos** para investigar degradação prolongada. Feche o menu e jogue normalmente. Não é preciso procurar defeitos. A contagem começa quando o jogo captura o cursor. Menus, teclado, segundo plano e perda de captura interrompem a janela. A retomada usa uma nova referência temporal.
3. O coletor termina sozinho. Para encerrar antes, volte ao mesmo menu e segure a linha para escolher **Encerrar e salvar**. É preciso pelo menos uma janela completa. Um intervalo parcial final é descartado.
4. Aguarde a gravação. Segure a mesma linha e escolha **Compartilhar último JSON**. Também há uma cópia em Arquivos → No Meu iPhone → Dragon Launcher → DragonReports. Selecione o JSON mais recente. Não envie um mundo ou o log completo. Remova gravações antigas pelo app Arquivos quando não forem mais úteis.

A coleta é local e voluntária. O app escreve um arquivo por sessão e atualiza esse mesmo arquivo de modo atômico a cada 30 janelas e nas pausas. Encerramento abrupto pode perder as janelas ainda não gravadas. Não há leitura de inventário, conta, chat ou coordenadas. O teste não controla o jogador, não abre mundos e não automatiza partidas online. Não há acesso remoto ao iPhone.

## Como a equipe interpreta os dados

```sh
python3 scripts/dragon_report.py /tmp/atual.json
python3 scripts/dragon_report.py /tmp/atual.json --baseline /tmp/referencia.json --output /tmp/comparacao.md
```

Execute com arquivos privados fora do checkout. Não grave os relatórios do aparelho no repositório. Saída 0 indica análise concluída sem alerta comparativo, 1 sinaliza possível regressão e 2 indica erro de dados ou comparação inadequada. Uma análise individual pode incluir avisos e retornar 0.

| Sinal | Interpretação |
| --- | --- |
| Swaps por segundo | Cadência observada após o retorno de br_swap_buffers. Uma rota sem chamadas observáveis não comprova zero FPS. |
| p50, p95, p99, máximo | Intervalos em milissegundos. O resumo usa a mediana dos percentis por janela. Não é o percentil global nem tempo da GPU. |
| over50 e over100 | Intervalos de pelo menos 50 e 100 ms. O segundo grupo está incluído no primeiro. |
| CPU | Tempo de usuário e sistema do processo dividido pelo tempo da janela. Pode ultrapassar 100% com múltiplos núcleos. |
| Memória e estado térmico | Footprint físico do processo em MiB e categoria térmica do iOS de 0 a 3. Não representam heap Java nem temperatura em graus. |
| dropped | Perda de amostras por contenção ou tempo não crescente. Recusar comparação quando houver perdas. |

Compare somente mesmo dispositivo, versão, mundo, mods, percurso, distância de renderização, energia, gravação e condições térmicas equivalentes. Esses dados não são inferidos pelo JSON. Separe Forge 1.7.10 com Java 8 e DBC de 1.20.1 com Java 17. O analisador exige mesma origem e cenário, duração dentro de 10%, sem perdas e ao menos dez janelas com intervalos em cada captura física. Verifique se há trechos sem cobertura. Repita antes de atribuir causalidade.

O alerta é disparado se a taxa de swaps cair ao menos 10%, se a mediana dos p95 subir ao menos 20% e 2 ms ou se os intervalos de 50 ms ou mais aumentarem em pelo menos 0,5 por segundo. São critérios iniciais de triagem. Uma regressão reproduzida merece correção antes da promoção. A meta de 60 FPS corresponde a cerca de 16,67 ms por quadro.

## Histórico da auditoria inicial

- Em `Natives/SurfaceViewController.m`, o CADisplayLink já executa o processamento de entradas e a atualização do monitor. A P1 reutiliza o relógio, lê os recursos aproximadamente uma vez por segundo e grava fora da thread da interface. O indicador da Home permanece separado.
- Em `Natives/egl_bridge.m`, o contador anterior mostrava a média de chamadas. Uma média pode esconder travadas. A P1 mede intervalos monotônicos em `pojavSwapBuffers`, com histograma de tamanho fixo em `Natives/DragonBenchmark.h`. A renderização não espera o leitor. A quantização é de até 0,1 ms até 100 ms e 1 ms até 1 s. Acima de 1 s o último grupo usa o máximo.
- Em `Natives/DragonProfiler.h`, o coletor agrega os números, registra perdas, pausa e retoma sem converter uma ida ao menu em travada. A sessão macOS verifica o ciclo com tempos injetados. Os resultados desse teste ficam em diretório temporário.
- Em `Natives/JavaLauncher.m`, o limite do heap é configurado na inicialização da JVM. Uma alta no footprint não identifica sozinha pressão no heap. Não alterar heap, GC, JIT ou o renderizador sem uma comparação controlada.
- O teste estável simula 60 chamadas por segundo. O teste com pausas simula 48, com duas pausas de pelo menos 50 ms por segundo, uma delas superior a 100 ms. Os dois duram 30 segundos simulados. Esses números são entradas de teste.
- A P1 ainda não isola custo de GPU, GC, chunks ou mods. Investigar esses fatores somente quando houver indícios. O estudo de Minecraft Rust permanece separado da rota Java e não integra este pacote.
