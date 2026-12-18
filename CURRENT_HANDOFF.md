# Dragon Launcher — continuidade v3

## 17/12/2026 — Build 43 R20 e R21

Branch alpha-v0.3-controls. R20 c8812ea7386ab8eabf2c607cba374c1529c3d1b5, [Alpha 50205166662](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50205166662), 44 testes. R21 ca0891baa695d0ce7f7c973cd5cfbf191657c7d3, [Alpha 50206934851](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50206934851), 45 testes. Ambas concluídas com sucesso, Full e Slim verificados.

R20 substituiu a frente plana por seis volumes com pivôs exportados do Blender 4.3.2, mapeamento de seis faces e camada externa, emotes, movimento de cabeça e braços em repouso e pausas térmicas. R21 incorpora três panoramas compostos com texturas do ZIP de 1.7.10 enviado pelo proprietário. A skin importada por conta tem prioridade. Sem ela, busca em segundo plano o Steve nos JARs vanilla locais de 1.7.10 e 1.20.1, nessa ordem, via UnzipKit. Sem o JAR compatível usa arte adaptada do vídeo. Sem enviar o ZIP ou a skin avulsa ao GitHub. Alterações só na Home, sem mudar skin online, Java, JIT ou controles.

Arte da R21 gerada com scripts/dragon_textures.py em cópia local e modelo via scripts/dragon_rig.py. Prévias Dragon-R21.html, Dragon-R21.mp4 e Dragon-R21.blend entregues separadamente. O aplicativo usa Core Animation e a geometria exportada, sem motor Blender em execução.

R16 parcial em 17/12, vídeo no iPhone 15 com Xbox. Foco de M para Voltar (2–3 s), atalho X invisível em Comandos (19 s), seta sobre inventário (2min06). Proprietário relata melhora do analógico. DBC e Studio vistos, sem homologação completa. Estado térmico Sério em várias amostras. Última homologação explícita R7. R17 sem teste físico. R18 sem teste físico. R19 aguarda iPhone 15. R20 e R21 sem homologação física.

12 C e 32 Python locais passaram na R21. A intro original foi validada pelo CI. Blender renderizou 192 quadros em 8 segundos. Prévia HTML com lógica simulada em Node, sem teste visual de navegador. Reprodução local das três paisagens e conversão 64×32 para 64×64 com hashes idênticos. Prévia usa o ZIP fornecido, o app carrega texturas do personagem em tempo de execução.

Recuperação R20 c8812ea7386ab8eabf2c607cba374c1529c3d1b5, anterior R19 5334bf7e260180f4e88d3e96a25941e9cb725536. Última homologação explícita R7, R16 parcial.

Validar R21 no iPhone 15 com Xbox em uma sessão. Verificar volume, laterais, transparência, repouso e emotes. Comparar com e sem JAR vanilla, trocar conta durante leitura, restaurar skin e confirmar prioridade do PNG. Alternar os três fundos, reabrir, conferir pausa em Reduzir Movimento e economia de energia, importar PNG 64×64 e 64×32, rejeitar formato inválido, trocar conta, testar os três emotes e restaurar Dragon. Abrir Modpacks e voltar. Conferir intro e Home em ambos os lados, margens, conta, atalhos, retorno, LB/RB, perfis, emotes, paisagens e carregamento. Testar M → e Z ←, troca vertical, favoritos com X e toque longo, salvar, cancelar, reabrir e enviar. Verificar centro do cursor em inventário, craft, DBC e retorno de foco. Manter roteiro anterior para itens não testados, inclusive 1.20.1. Sem Build 44 ou Rust nesta etapa.
