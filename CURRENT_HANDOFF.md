# Dragon Launcher — continuidade v3

## 18/12/2026 — Build 43 R24

Branch alpha-v0.3-controls, código a64daa54a60180c640755e57a073a30ef097bc34. [Alpha 50243704485](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50243704485) concluído com sucesso. 48 testes (12 C e 36 Python), Full e Slim verificados.

Home do iPhone com Modpacks, Perfis e Controles agrupados no centro superior, Notícias e Ajustes à direita. Cartão de versão, perfil e Jogar. O menu carrega as opções antes da primeira navegação. Se a coluna primária estiver ausente ou não trocar a tela visível, a Home empilha o controlador original com retorno. Gamepad Studio, HUD, mapeamentos, mundos, Java e JIT preservados.

Análise estática do APK Obsidian 0.7.0-beta.4 arm64 enviado pelo proprietário. Consultados README e design_tokens do kit de UI, perfis e nomes de componentes do DEX. Organização visual adaptada em UIKit com a identidade Dragon. Nenhum recurso ou código Android incorporado.

R16 parcial em 17/12, vídeo no iPhone 15 com Xbox. Foco de M para Voltar (2–3 s), atalho X invisível em Comandos (19 s), seta sobre inventário (2min06). Proprietário relata melhora do analógico. DBC e Studio vistos, sem homologação completa. Estado térmico Sério em várias amostras. Última homologação explícita R7. R17 sem teste físico. R18 sem teste físico. R19 aguarda iPhone 15. R20 e R21 sem homologação física. R22 pendente no iPhone. R23 com falha de acesso aos atalhos superiores relatada pelo proprietário. R24 aguarda validação física.

47 de 48 testes locais passaram. A cópia parcial não tinha DragonIntro.mp4. O teste correspondente passou no Actions com o recurso original. Prévia HTML com os cinco atalhos superiores exercitados em DOM simulado. Os testes de contrato não reproduzem os toques no UIKit.

Recuperação R23 971b6610accf25bf46451f985fac056e81da4463, Alpha 50231445295. Última homologação explícita R7, R16 parcial.

Validar R24 no iPhone 15 com Xbox em uma sessão. Após abertura a frio, tocar primeiro em Controles, abrir Toque e Gamepad Studio, voltar ao Início. Repetir com Ajustes como primeiro toque. Verificar retorno, LB/RB, perfis, Notícias, Modpacks, conta e Jogar, sem tela duplicada. Conferir tamanho e margens em ambos os lados. Manter roteiro R23 de avatar, emotes, fundos, contas, PNG e pausas. Testar M → e Z ←, edição e envio de favoritos, cursor de inventário, DBC e 1.20.1. Sem Build 44 ou Rust nesta etapa.
