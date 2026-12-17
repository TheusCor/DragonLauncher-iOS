# Dragon Launcher — continuidade v2

## 17/12/2026 — Build 43 R15

Branch alpha-v0.3-controls, código 6a24f8721bbb5fde6f312bd086dc883b5deed201. [Alpha 50084722657](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50084722657) concluído com sucesso. Suíte de 39 testes, verificação de identidade e vídeo nos IPAs Full e Slim concluídas.

Ajustes e a folha aberta via X usam DragonBackdrop, cartões, ícones e realces comuns. Removida a saída de versão, dispositivo e PID do rodapé. Preservados os textos de ajuda, permissões de partida e retorno de preferências. Reutilização da célula restaura quebra de linha. Ao terminar ou pular, dissolução de 360 ms sobre a Home, com blocos entrando em sequência. Com Reduzir Movimento, somente 150 ms de dissolução. Falha, tempo limite e perda de atividade mantêm limpeza direta. Vídeo, perfis, motor, Java e HUD preservados.

12 C com GCC e UBSan e 26 Python passaram. As novas verificações de código passaram antes do teste do MP4, ausente no ambiente local. Sem execução local de UIKit. R13 (235b9ae) no iPhone 15, captura de Ajustes com rodapé técnico e relato de transição brusca e preferências azuis via X. R14 elogiada em simulação apenas. R15 sem teste físico. R7 última homologação explícita. Recuperação de código R14 em b3b95cd6ae426a854b5a19bf30fc91687a2e1ded. Referência homologada R7 em 812194d0.

Priorizar o fechamento do gamepad na Build 43. Revisar em lote o fluxo de jogo com Xbox, automatizar os testes aplicáveis e consolidar pendências físicas em uma sessão no iPhone 15. Manter a R15 como candidata e apresentar prévias interativas das mudanças visuais.

Após concluir o gamepad e as demais pendências da etapa atual, avançar com um protótipo separado de cliente nativo em Rust para iOS. Avaliar Pomme, licença, viabilidade no iPhone 15 e compatibilidade antes de integrar. Preservar o caminho Java para Forge, Fabric e DBC. Sem implementação Rust agora ou alteração da ordem já prevista para a Build 44.

A aparência dos Ajustes foi aprovada na prévia. Validação física pendente.

Preservar org.theuscor.dragonlauncher, identidade, HUD, Guide, Studio, perfis, Java e JIT. Build 43 em lotes com prévias interativas. Remover rodapé técnico, unificar estilo das preferências via X e suavizar entrada da Home. Não avançar à 44 sem aprovação.

## 17/12/2026 — Build 43 R15 — sessão única com iPhone 15 e Xbox

1. Na partida fria, observar som, último quadro, entrada da marca, carrossel e perfil e resposta ao toque. Em outra abertura, quando conveniente, pular ou interromper em segundo plano. Com Reduzir Movimento, sem deslocamento.
2. Conferir Ajustes e, na partida, X → Configurações. Sem rodapé técnico. Conferir fundo, setas, ícones, seletores, campos bloqueados, textos longos, fechamento e retomada da partida.
3. Integrar o roteiro R14 de seletor, DBC, favoritos, inversão da rolagem e cursor diagonal na mesma sessão. Um único relato de falhas e itens sem testar.
