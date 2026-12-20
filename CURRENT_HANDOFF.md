# Dragon Launcher — continuidade v3

## 20/12/2026 — Dragon Launcher DLW5

Branch experiment/dragon-living-world, código 3bb6b5ad74878224ac3d0227bb98cb39c33a9d88. [Actions 50646756150](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50646756150). Build e conferência dos IPAs Full e Slim aprovadas. Teste físico da skin na DLW5 pendente. [DragonLauncher-DLW5-slim](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50646756150/artifacts/17375445417) · [DragonLauncher-DLW5-full](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50646756150/artifacts/17374907051)

DLW4 no iPhone 15 em 20/12. O proprietário aprovou o crescimento do terreno e o fade-in. Na gravação de 85,93 s com a conta Microsoft aparecem vãos no cabelo em repouso (7,8 e 74 s) e durante o carinho (69,6 a 70,1 s). O mesmo defeito foi relatado na conta local. Homologação parcial da DLW4.

O avatar usava duas caixas concêntricas, com 80 e 90 unidades na cabeça. A transparência expunha o espaço entre as superfícies. O desenho agora combina base, piscadas e detalhes por face, sem afastar cabelo, chapéu, roupas ou mangas. A segunda camada mantém suas cores e transparência e perde o relevo extra na Home. O arquivo PNG permanece intacto. O formato local 64×64 usa braços finos quando as duas áreas de braço têm a borda transparente correspondente. Na dúvida mantém o modelo clássico. O formato 64×32 continua espelhado e a conta Microsoft conserva o modelo oficial. Ajustada a tipagem da lista de camadas de blendOutPose.

Passaram a suíte do Actions, os testes locais do avatar e a verificação de 300 recortes de textura para braços clássicos, finos e formato antigo. O novo teste detectou seis mudanças inválidas em cópias temporárias. Na simulação geométrica local de 540 poses, o centro de cada pixel da camada externa ficou dentro da projeção da cabeça. As seis sequências de 54 valores do carinho permaneceram idênticas. A simulação não reproduz o compositor do iOS. O aviso de blendOutPose desapareceu. O Xcode apontou conversão implícita de CGImageAlphaInfo para CGBitmapInfo na máscara kCGImageAlphaOnly e as APIs antigas do seletor de PNG. Avisos sem erro de compilação.

Mantidos Dragon Launcher, org.theuscor.dragonlauncher, terreno, fade-in, cachorro, emotes e login. Recuperação pela [DLW4](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50582821670) ou [Alpha R28](https://github.com/TheusCor/DragonLauncher-iOS/actions/runs/50392478248) enquanto os artefatos estiverem disponíveis. A Alpha permanece em 9364a8fe4e551d26793543f50da02f555a8de6c4. Última homologação integral explícita R7. R16, R24 e DLW4 parciais.

Conferir as duas contas na DLW5 em uma rodada. Se aprovado, encerrar a interface e retomar o planejamento de desempenho e Minecraft Host conforme orientação do proprietário. Sem promoção automática à Alpha.

1. Com backup externo e a mesma conta do SideStore, atualizar o Dragon Launcher. Conferir dados, perfis e mundos. Verificar a entrada do vale aprovada na DLW4.
2. Na conta Microsoft, observar o cabelo contra o céu em repouso, ao girar a cabeça, piscar e chamar o cachorro. Conferir franja, olhos, ombros e cotovelos durante os dois carinhos e emotes.
3. Repetir na conta local com PNG 64×64 de braços finos e clássicos e 64×32 com segunda camada na cabeça. Trocar de conta e conferir a skin correta após retornar. Registrar o resultado antes de encerrar a interface.
