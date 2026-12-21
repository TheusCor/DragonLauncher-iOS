# Dragon Launcher — continuidade v3

Por orientação do proprietário em 20/12/2026, use sempre pelo menos um subagente em cada tarefa do Dragon Launcher. Nas tarefas pequenas, delegue uma verificação delimitada. Separe trabalhos independentes, evite análises duplicadas e mantenha a integração com o coordenador. Informe indisponibilidade ou falhas reais se não for possível executar um subagente.

## 21/12/2026 — P5–P8 · Build 116

P5 registra até 32 pausas por janela, perda de detalhes, tempo dentro e fora do swap e CPU da thread. Correlação externa opcional com GC e marcadores de terreno, mods e driver. P6 compara capturas de renderizadores distintos em blocos ABBA. P7 permite ajustar a frequência visual dos monitores e comparar Padrão P4 e Economia em quatro minutos, sem reduzir a frequência dos controles. P8 compara C e Rust na análise de rajadas no laboratório. Java, JIT, memória, distância de renderização, motor e interface da Home preservados.

Suíte local Linux e QA no macOS concluídas. ASan/UBSan locais com LeakSanitizer desativado por ptrace. O laboratório do Actions verificou a equivalência do analisador C e Rust e de 55.296 pixels RGBA no Mesa. Verificação do IPA Full pelo Actions, incluindo identidade, Java 8/17 e intro. Nenhuma conclusão de FPS ou autonomia no aparelho.

[Actions #116](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50810975335), código 11291838b04d84fea50cd5a2dc5ec72efb7b4c2c. Recuperação P4 (#115) em 0084462d8259fc88dfc64a864f4eac5b90704dd9.

- [DragonLauncher-P8-full](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50810975335/artifacts/17442253503)
- [Dragon-QA-P8](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50810975335/artifacts/17442201644)
- [Dragon-Lab-P8](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50810975335/artifacts/17440524301)

Uma única validação física no iPhone 15. Conferir as oito linhas em paisagem. Minecraft 1.7.10 com DBC e 10 chunks, frio, sem carga nem gravação. Segurar Dragon Performance, selecionar Comparar monitor · 4 min, fechar o menu e repetir o mesmo circuito de um minuto quatro vezes. Compartilhar o JSON em privado. Avaliar cobertura, temperatura e pausas. Meta A de 45 FPS sem teto. Não trocar motor ou promover à Alpha sem evidência e autorização.

[Guia](docs/DRAGON_PERFORMANCE.md)
