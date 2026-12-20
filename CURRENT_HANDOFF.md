# Dragon Launcher — continuidade v3

## 20/12/2026 — Dragon Launcher DLW4

Branch experiment/dragon-living-world, código 7891bda9fbd77ad6b9d3b643d173653136400662. [Actions 50582821670](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50582821670). CI aprovado. IPAs Full e Slim verificados. Aguardando teste físico da DLW4 no iPhone 15. [DragonLauncher-DLW4-slim](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50582821670/artifacts/17348901386) · [DragonLauncher-DLW4-full](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50582821670/artifacts/17348319521)

Na gravação da DLW3, o cachorro corre e o personagem acena. O usuário aprovou a corrida e relatou gestos lentos e interrompidos, sombra em barra e chão plano. Em cerca de 67 s não se percebe montagem, vento ou voo. A gravação não permite atribuir uma causa única.

A Home usa um vale único e ignora preferências antigas de paisagem. O terreno cresce de 49% a 100% em ondas de trás para frente, com fade de entrada e duração total de 3,65 s. Duplo toque repete a montagem. Gramado 3D, sombra radial, rajadas com raízes fixas, shader de folhagem e rio, partículas e voo de 18 s. O toque no dragão aciona fogo. Relógio e céu seguem a hora local. Modo normal a 30 quadros/s, Pouca Energia a 20, estado térmico sério a 10 e pausa no crítico ou em Reduzir Movimento. São limites configurados. O avatar respira e pisca, acompanha o cachorro com a cabeça e o corpo, faz carinho em dois momentos e suaviza a troca de emotes. Preservada a corrida aprovada. Seis cartões com ilustrações. Importação de PNG só para contas locais. Contas Microsoft usam UUID público, consulta oficial e cache em memória por conta com suporte a braços finos. Mantidos Dragon Launcher e org.theuscor.dragonlauncher.

Testes locais de malha, relógio, montagem, voo, ciclo do avatar, interface e isolamento de skins, C11 com ASan/UBSan e regressões do Actions passaram. Prévia de 22 s com skin ilustrativa e simulador WebGL do vale examinados. Iluminação e vento aproximados nas prévias. Metal, temperatura, gestos, desempenho e troca real de contas ainda precisam do iPhone. O Xcode avisou sobre o tipo da sombra CALayer acrescentada a uma lista de CATransformLayer em blendOutPose. A iteração só usa métodos de CALayer. Também há avisos de API antiga do seletor de PNG. Revisar essas declarações na próxima alteração de código sem recompilar apenas por elas.

Recuperação pela [DLW3](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50506762269) ou [Alpha R28](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50392478248) enquanto os artefatos estiverem disponíveis. A Alpha permanece em 9364a8fe4e551d26793543f50da02f555a8de6c4. Última homologação integral explícita R7. R16 e R24 parciais.

Validar a DLW4 no iPhone 15 em uma rodada. Registrar resultado, falhas e evidência antes de qualquer promoção à Alpha.

1. Com backup externo e a mesma conta no SideStore, instalar sobre a versão anterior. Verificar nome, dados, perfis, instâncias, mundos e controles.
2. Abrir em paisagem com e sem pular a intro. Conferir montagem, enquadramento, céu e relógio. Dar dois toques na área livre do cenário para repetir. Verificar vento, raízes, água, voo em 18 s e toque no dragão.
3. Conferir sombra, pés, cabeça e segunda camada da skin ao girar. Ver a chegada do cachorro, contato da mão nos dois carinhos, respiração e piscadas. Abrir os seis emotes por toque e controle, chamar o cachorro, pular e trocar de gesto durante a visita.
4. Alternar conta local e Microsoft, testar braços clássicos e finos, troca rápida de conta, volta sem rede e comparação com o perfil oficial. A galeria deve aparecer só na conta local.
5. Retomar do segundo plano, conferir mudança de minuto, Pouca Energia e Reduzir Movimento. Observar aquecimento, pausas e retorno do jogo. Registrar vídeo e condições se houver falha.
