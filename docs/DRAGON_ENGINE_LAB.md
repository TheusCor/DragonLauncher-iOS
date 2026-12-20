# Investigação dos motores · P4

**Decisão.** Manter o cliente Java e a seleção de renderizador existente. O relatório P1.2 não registrou qual ponte estava ativa. A P4 identifica a seleção durante a inicialização e distingue espera dentro da apresentação de tempo fora dela. Nenhuma configuração do usuário foi trocada.

## Caminhos auditados

| Rota da P4 | Código no repositório | Consequência |
| --- | --- | --- |
| gl4es | [egl_bridge.m](../Natives/egl_bridge.m), funções pojavSetWindowHint e pojavInitOpenGL | Quando em automático com dica de contexto 1 ou 2, ou ainda sem decisão ao iniciar OpenGL, o código escolhe GL4ES. Confirmar pelo JSON antes de concluir qual rota a versão antiga usou. |
| mobileglues | [egl_bridge.m](../Natives/egl_bridge.m), dica de versão principal | Outras dicas no modo automático podem selecionar MobileGlues. A configuração do perfil e o contexto solicitado importam. |
| angle | [JavaLauncher.m](../Natives/JavaLauncher.m), [gl_bridge.m](../Natives/ctxbridges/gl_bridge.m) e [CMakeLists.txt](../Natives/CMakeLists.txt) | O nome inicial de biblioteca atribuído à JVM em automático pode mudar. O wrapper tinygl4angle fornece a resolução de EGL no caminho compartilhado. O tipo de configuração pedido à EGL distingue a seleção explícita do wrapper das rotas ES. |
| zink | [egl_bridge.m](../Natives/egl_bridge.m) e [osm_bridge.m](../Natives/ctxbridges/osm_bridge.m) | O código de OSMesa seleciona o driver zink. O swap chama glFinish e agenda uma atualização de imagem na fila principal. O tempo após esse agendamento pode ficar fora do trecho medido. Verificar a disponibilidade no pacote. |
| unknown | [egl_bridge.m](../Natives/egl_bridge.m) | Sem identificação conclusiva. Não deduzir o renderizador pelo modelo do aparelho. |

A ponte EGL chama eglSwapBuffers. Há custos que o tempo em volta dessa chamada não separa, incluindo sincronização de apresentação e espera do driver. O identificador do relatório descreve a rota inicializada, sem comprovar o backend interno da GPU. O inventário do IPA só confirma arquivos. Não forçar uma opção ausente nem retirar a sincronização de OSMesa sem um teste de propriedade e vida útil dos buffers.

## Experimentos reproduzíveis

Em Linux com Mesa EGL, GLES2, driver llvmpipe, compilador C11 e rustc, execute os comandos abaixo na raiz.

```sh
bash scripts/dragon_lab.sh artifacts/lab
python3 scripts/dragon_gl_probe.py > artifacts/lab/gles.md
bash scripts/dragon_qa.sh
```

O workflow verifica C e Rust no Linux e usa Foundation no macOS. Os ensaios são sintéticos e não carregam uma instalação do Minecraft. Para repetir na mesma revisão, consulte o código e os arquivos do Actions. Os resultados abaixo vêm do job [laboratory #115](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50690678363/job/156417008998).

### OpenGL ES real, rasterização por software

O ensaio cria uma superfície fora da tela e desenha um mosaico com 384 peças. A leitura confirmou todos os 55.296 pixels RGBA idênticos antes e depois dos ensaios. As medianas são de 30 pares alternados com seis de aquecimento, em OpenGL ES 3.2 Mesa llvmpipe. Submissão inclui Python e ctypes. Os totais são medianas próprias.

| Chamadas | CPU na submissão | Submissão | Espera de glFinish | Total |
| --- | ---: | ---: | ---: | ---: |
| 384 | 0,2861 ms | 0,2873 ms | 0,0677 ms | 0,3526 ms |
| 1 | 0,0339 ms | 0,0344 ms | 0,0693 ms | 0,1038 ms |

Agrupar ajudou este mosaico. Não há evidência de que chamadas reais dos mods compartilhem estado, ordem e transparência compatíveis. Não aplicar agrupamento global ao jogo. O ensaio não mede Metal ou o iPhone.

### CPU, alocação e Rust

O [teste em C](../tests/dragon_lab.c) e a [versão Rust](../tests/dragon_lab.rs) conferiram as mesmas assinaturas e contagens em 1.048.576 comandos por cenário. Medianas de nove execuções por variante, em ms por lote. São operações de CPU com estado simulado.

| Cenário | C sem cache | C com cache | Rust com cache |
| --- | ---: | ---: | ---: |
| Estado repetido 16 vezes | 2,271 | 2,148 | 2,066 |
| Estado sempre diferente | 2,261 | 2,266 | 2,512 |

O resultado muda conforme o padrão de chamadas. Os compiladores e representações diferem. O ensaio verifica equivalência de uma função restrita, sem demonstrar desempenho de um cliente completo em Rust. Reescrever o cliente não preservaria automaticamente a integração Java com Forge, DBC e demais mods.

- No teste de memória, reutilizar um buffer de 256 bytes reduziu 65.536 alocações para uma. A mediana caiu de 1,200 para 0,806 ms. Buffers ainda em uso pela GPU exigem controle de vida útil diferente.
- No teste atômico, agrupar em 64 operações reduziu a mediana de 4,889 para 0,076 ms em uma thread. Só o total final é equivalente. O launcher mantém a visibilidade por quadro para evitar atrasos no monitor.

## Como decidir a próxima mudança

Se a apresentação concentrar as pausas, verificar modo de apresentação e sincronização da rota registrada antes de testar um renderizador alternativo. Se a maior parte ficar fora dela, correlacionar com o percurso e o carregamento de terreno e isolar atividade da JVM e dos mods. Nenhum dos dois números atribui sozinho uma causa. Não comparar sessões com condições térmicas ou configurações diferentes como se fossem um teste controlado.

## Inventário verificado do pacote

A verificação dos dois IPAs na [build #115](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50690678363) encontrou libEGL, libGLESv2, libOSMesa.8.dylib, libgl4es_114.dylib, libmobileglues.dylib e libtinygl4angle.dylib. A variante Full também passou nas verificações de Java 8 e 17. A presença das bibliotecas não demonstra compatibilidade de cada rota com cada mod.
