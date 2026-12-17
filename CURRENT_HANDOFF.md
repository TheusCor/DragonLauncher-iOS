# Dragon Launcher — continuidade v3

## 17/12/2026 — Build 43 R18

Branch alpha-v0.3-controls, código efc8263935abae4f440842fd61fdcb31e68d5bdb. [Alpha 50183325118](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50183325118) · in_progress / pendente. Em acompanhamento, conferir Actions antes da instalação.

Home em paisagem no iPhone, com marca Dragon Launcher, três paisagens e avatar original articulado em UIKit. Emotes locais pelo rosto sorridente (acenar, comemorar e dançar). Sem skin dinâmica nem emotes no servidor. Perfis, Notícias, Controles e Ajustes nos cantos, atalho para Início, LB/RB e tela anterior nos três pontos. Carregamento com NSProgress na preparação de recursos antes do JIT, preservando a intro. Java mantido, Rust adiado. Inclui R17.

R16 parcial em 17/12, vídeo no iPhone 15 com Xbox. Foco de M para Voltar (2–3 s), atalho X invisível em Comandos (19 s), seta sobre inventário (2min06). Proprietário relata melhora do analógico. DBC e Studio vistos, sem homologação completa. Estado térmico Sério em várias amostras. Última homologação explícita R7. R17 sem teste físico. R18 sem teste físico.

12 testes C com GCC e UBSan e 29 Python passaram localmente. Verificações do código da intro passaram, MP4 original indisponível na cópia local. Layout verificado matematicamente em cinco dimensões. Prévia HTML com lógica básica simulada, sem validação visual no navegador ou no iPhone.

Recuperação R17 7bf3fb1b1bfd1709a12597f358239aa4a5c0e8cd · [Alpha 50180864079](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50180864079) aprovada no CI. R7 segue como última homologação explícita.

Validar R18 em uma sessão. Conferir intro e Home em ambos os lados, margens, conta, atalhos, retorno, LB/RB, perfis, emotes, paisagens e carregamento. Uma sessão no iPhone 15 com Xbox. Testar M → e Z ←, troca vertical, favoritos com X e toque longo, salvar, cancelar, reabrir e enviar. Verificar centro do cursor em inventário, craft, DBC e retorno de foco. Manter roteiro anterior para itens não testados, inclusive 1.20.1. Sem Build 44 ou Rust nesta etapa.

Teclado com navegação lateral limitada à fileira, indicação de A inserir e X editar, toque longo para editar sem inserir. Menu salva a edição, B cancela. Inserir e enviar continuam separados. Ponto vermelho translúcido de 10 pt com contorno claro na origem do clique no jogo e na navegação virtual nativa. Sensibilidade e coordenadas mantidas.
