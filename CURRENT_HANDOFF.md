# Dragon Launcher — continuidade v3

## 18/12/2026 — Build 43 R26

Branch alpha-v0.3-controls, código 103b3bdd5f73e57cc133da3df993da397348ff37. [Alpha 50335519559](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50335519559) concluído com sucesso. 50 testes (12 C e 38 Python), Full e Slim verificados.

Vale com entrada em blocos por máscara, gramado fixo, cor e contraste Core Image, dragão voxel próprio com giro, fogo e toque. Lobo articulado, piscadas, olhar e carinho com prioridade de emotes. Barra compacta, busca Modrinth com saída para página de mods e shaders, instalador de modpacks preservado. Galeria local por conta de até oito importações. Faixa de progresso, JIT externo preservado.

Quatro referências do proprietário. O cenário simula chunks sobre o panorama da R25 e usa pós-processamento. Sem mundo ativo, mudança no renderizador do jogo, instalação automática de mods individuais ou publicação de skins.

Última homologação explícita R7, R16 parcial. R24 parcial em 18/12. Gravação de 398 s com controle mostra Perfis em 10 s, Controles em 16 s, Studio em 34 s, Ajustes em 52 s, Home em 58 s, folha de skin em 64 s e DBC depois. Falta de retorno por toque relatada em teste separado. Não inferir estado térmico ou causa exata da pausa só pelo vídeo. R25 aguarda iPhone. R26 pendente no iPhone.

R19, R24, R25 e R26 passaram localmente. Prévia Dragon-R26.html em Biblioteca com skins privadas, catálogo ilustrativo e lógica de navegação testada em Node com DOM simulado. Chromium sem binário, sem validação visual ou física.

Recuperação R25 038f6ff8aa182bd3044dadef1df48f735ca47b98, Alpha 50320578009. Última homologação explícita R7, R24 parcial.

Validar em uma sessão no iPhone 15. Abrir em paisagem, conferir blocos e sombras, observar lobo e dragão por 45 s, tocar no dragão, interromper carinho com emote, testar Mods, Shaders e Modpacks, importar e alternar duas skins, trocar conta, voltar por toque e B, conferir Gamepad Studio e iniciar DBC com JIT externo. Verificar pausa e retorno, Reduzir Movimento e baixa energia. Após validação, retomar desempenho conforme autorização.

Arquivos da R26 — Natives/DragonValley.h, Natives/DragonCompanion.h, Natives/DragonLobby.h, Natives/DragonCatalog.h, Natives/LauncherProfilesViewController.m, Natives/LauncherNavigationController.m, tests/dragon_build43_r26_test.py, .github/workflows/dragon-identity.yml

## 18/12/2026 — Protocolo de execução econômica

Registrado em [AGENTS.md](AGENTS.md#protocolo-de-execução-econômica--18122026): modelo por função e risco, delegação só quando útil, compilação em lotes e relatório do que foi efetivamente executado. O fluxo vigente de retomada em START_HERE.md e as regras anteriores permanecem. Atualização só documental, sem nova revisão de código ou teste no iPhone.

## 18/12/2026 — Lote de animações R27

Mudança nativa isolada: o dragão segue um arco contínuo e plana no trecho central; preservados toque, fogo, cenário e folhagens. O companheiro voxel nativo vira antes da volta e usa passadas diagonais com patas de apoio e sombra sincronizadas à posição. Sem importação de novos GLBs nem alteração das telas, HUD ou perfis.

Validação local no Linux: 12 testes C e 38 Python passaram, incluindo o teste compilado da passada e a continuidade do arco. R26 permanece a última fotografia de CI verificada neste arquivo; consultar o workflow Alpha pelo SHA do lote. R27 ainda precisa de verificação visual no iPhone 15: observar uma passagem inteira e a ida/volta do companheiro com um ponto fixo no chão; conferir toque no dragão e ativar e desativar Reduzir Movimento na mesma sessão.
