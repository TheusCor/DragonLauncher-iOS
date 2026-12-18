# Dragon Launcher — continuidade v3

## 18/12/2026 — Build 43 R23

Branch alpha-v0.3-controls, código 971b6610accf25bf46451f985fac056e81da4463. [Alpha 50231445295](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50231445295) concluído com sucesso. 47 testes (12 C e 35 Python), Full e Slim verificados.

Home principal em paisagem no iPhone sem atalho de três pontos. Mantida tela clássica como fallback em área insuficiente e em outros dispositivos. Personagem 15% menor com cotovelos segmentados, repouso com respiração a partir da cintura, olhar por hover, arrasto e cursor nativo do controle. Tocar no personagem abre cinco emotes. Movimento de quatro grupos de copas por profundidade usando projeção da geometria das árvores. Ajustados recortes, encosta e margem do lago. Conta apresentada a partir do controlador visível, seletor sem perfis abre Perfis. Sem alteração em Java, JIT, mundos ou emotes do jogo.

Vídeo de referência enviado pelo proprietário. Respiração e olhar próprios. Adaptações locais dos emotes Look Around e Jump de Kale Ko, CC0-1.0, https://github.com/KosmX/Emotecraft-emotes/tree/3a0b644eb896542dc6c2c8fe519bf5a9e00a8a5f/emotes. Sem uso do motor do mod ou arquivos de animação das versões recentes do Minecraft. Prévias Dragon-R23.html, Dragon-R23.jpg, Dragon-R23.mp4 e Dragon-R23.blend entregues separadamente.

R16 parcial em 17/12, vídeo no iPhone 15 com Xbox. Foco de M para Voltar (2–3 s), atalho X invisível em Comandos (19 s), seta sobre inventário (2min06). Proprietário relata melhora do analógico. DBC e Studio vistos, sem homologação completa. Estado térmico Sério em várias amostras. Última homologação explícita R7. R17 sem teste físico. R18 sem teste físico. R19 aguarda iPhone 15. R20 e R21 sem homologação física. R22 pendente no iPhone. R23 pendente no iPhone.

12 C e 34 Python passaram localmente. O CI verificou o MP4 original. Lógica da prévia HTML simulada em Node, 380 quadros do Blender conferidos por amostragem. Prévia sem validação visual no navegador ou iPhone.

Recuperação R22 f1000c02787dd1b49882784ba83fabef359788e6, Alpha 50216898043. Última homologação explícita R7, R16 parcial.

Validar R23 no iPhone 15 com Xbox em uma sessão. Testar os 11 botões, ida e volta das páginas, abrir conta pela Home e por Jogar, perfil vazio, hover e arrasto, modo mouse no controle, cinco emotes, escala e respiração sem deslizar pés. Comparar iluminação e alinhamento da água e folhas nas três paisagens. Verificar nick curto e longo, troca de conta e seleção sem conta. Conferir pausas das animações. Verificar volume, laterais, transparência, repouso e emotes. Comparar com e sem JAR vanilla, trocar conta durante leitura, restaurar skin e confirmar prioridade do PNG. Alternar os três fundos, reabrir, conferir pausa em Reduzir Movimento e economia de energia, importar PNG 64×64 e 64×32, rejeitar formato inválido, trocar conta, testar os três emotes e restaurar Dragon. Abrir Modpacks e voltar. Conferir intro e Home em ambos os lados, margens, conta, atalhos, retorno, LB/RB, perfis, emotes, paisagens e carregamento. Testar M → e Z ←, troca vertical, favoritos com X e toque longo, salvar, cancelar, reabrir e enviar. Verificar centro do cursor em inventário, craft, DBC e retorno de foco. Manter roteiro anterior para itens não testados, inclusive 1.20.1. Sem Build 44 ou Rust nesta etapa.
