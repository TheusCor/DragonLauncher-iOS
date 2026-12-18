# Dragon Launcher — continuidade v3

## 17/12/2026 — Build 43 R19

Branch alpha-v0.3-controls, código 5334bf7e260180f4e88d3e96a25941e9cb725536. [Alpha 50189826132](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50189826132) concluído com sucesso. 43 testes (12 C e 31 Python), incluindo a intro. Full e Slim verificados e publicados.

Home horizontal com três cenários originais em blocos, panorama lateral com pausa por energia, temperatura e acessibilidade, escolha persistente, atalhos visuais de 36 pt com toque de 44 pt e acesso ao catálogo existente de modpacks. Conta acima do avatar. Skin PNG local por nome de conta, frente clássica e sobreposição nos três emotes, com restauração Dragon. Sem sincronização com o jogo, tema automático, galeria de múltiplas skins ou novo catálogo de mods individuais. Mantidos R17/R18, intro, Java e JIT. Rust adiado.

Referência visual do vídeo e de https://github.com/Gruktoolz/obsidian-better-together/releases/tag/v0.7.0-beta.4 (Android ARM64). A branch main consultada não fornece a implementação Android da interface. Código e arte próprios. Prévia Dragon-Launcher-R19.html e Dragon-Launcher-R19.png entregues separadamente.

R16 parcial em 17/12, vídeo no iPhone 15 com Xbox. Foco de M para Voltar (2–3 s), atalho X invisível em Comandos (19 s), seta sobre inventário (2min06). Proprietário relata melhora do analógico. DBC e Studio vistos, sem homologação completa. Estado térmico Sério em várias amostras. Última homologação explícita R7. R17 sem teste físico. R18 sem teste físico. R19 aguarda iPhone 15.

12 C com GCC/UBSan e 30 Python passaram localmente. O teste da intro exigiu o MP4 disponível no CI. Lógica da prévia HTML simulada em Node, sem validação visual no navegador ou aparelho.

Recuperação R18 efc8263935abae4f440842fd61fdcb31e68d5bdb, Alpha 50183325118. Última homologação explícita R7, R16 parcial.

Validar R19 no iPhone 15 com Xbox em uma sessão. Alternar os três fundos, reabrir, conferir pausa em Reduzir Movimento e economia de energia, importar PNG 64×64 e 64×32, rejeitar formato inválido, trocar conta, testar os três emotes e restaurar Dragon. Abrir Modpacks e voltar. Conferir intro e Home em ambos os lados, margens, conta, atalhos, retorno, LB/RB, perfis, emotes, paisagens e carregamento. Testar M → e Z ←, troca vertical, favoritos com X e toque longo, salvar, cancelar, reabrir e enviar. Verificar centro do cursor em inventário, craft, DBC e retorno de foco. Manter roteiro anterior para itens não testados, inclusive 1.20.1. Sem Build 44 ou Rust nesta etapa.
