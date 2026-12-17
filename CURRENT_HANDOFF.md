# Dragon Launcher — continuidade v2

## 16/12/2026 — Build 43 R14

Branch alpha-v0.3-controls, código b3b95cd6ae426a854b5a19bf30fc91687a2e1ded. [Alpha 49960010011](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/49960010011) concluído com sucesso. Full e Slim gerados.

Nos menus Java, o analógico direito envia um passo ao cruzar o limiar, aceita inversão imediata e repete após 300 ms conforme a inclinação. O cursor do analógico esquerdo mantém o limite de velocidade nas diagonais. Sem ajuste da câmera, detecção de slots ou alteração de perfis.

12 C com GCC e UBSan + 26 Python passaram. Actions passou nos 39 testes, incluindo o hash da intro. Identidade e MP4 idêntico ao original do repositório conferidos nos dois IPAs. Simulação local de rolagem a 30, 60 e 120 Hz passou. Sem execução UIKit local. Teste de direção com 40.401 pares. Na R13 o proprietário abriu o app e viu a introdução. Sem confirmação de áudio, reprodução completa, pulo, retorno ou controles. R14 sem teste físico. R7 última homologação explícita. Recuperação de código R13 em 235b9aea. Referência homologada R7 em 812194d0.

Manter R14 como candidata, sem exigir instalação intermediária. Consolidar pendências de controle e fazer uma única sessão física quando conveniente. Sem aprovação presumida.

Preservar org.theuscor.dragonlauncher, identidade, HUD, Guide, Studio, perfis, Java e JIT. Build 43, melhorias de controle em lote e testes autônomos. Evitar instalações intermediárias. Build 44 depende de aprovação explícita.

## 16/12/2026 — Build 43 R14 — sessão única opcional no iPhone 15 com Xbox

1. Na abertura, conferir som e enquadramento. Tocar para pular e voltar do segundo plano sem repetir a intro.
2. No seletor, cruzar as colunas pelo direcional, conferir nomes e ícones DBC e reabrir um favorito.
3. Em uma lista rolável Java, dar dois toques curtos e inverter o analógico direito. Segurar com inclinação média e máxima. No inventário, comparar cursor reto e diagonal, mover itens e testar craft com L3 se atribuído. Voltar ao jogo e conferir a câmera.

Registrar só falhas e lacunas em um retorno. O teste automático cobre a matemática do controle. A resposta do Minecraft depende da tela e do mod.
