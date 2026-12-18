# Dragon Skills Studio

As 13 skills de papel continuam sendo os pontos de entrada. Os 18 tópicos abaixo são **módulos de consulta local**, não 18 novos agentes ou pacotes carregados automaticamente. Se um ambiente não carregar skills, passe explicitamente a skill-base e a seção necessária ao agente.

| Tarefa | Skill-base | Módulo a abrir só se necessário |
| --- | --- | --- |
| Planejamento, retomada e orçamento | Core / Memory | [Coordenação](coordination.md) |
| UIKit/nativo, design e responsividade | Forge / Design | [Nativo e design](native-design.md) |
| Java, JNI, JIT, gráficos, Rust, térmica | Engine / Boost / Compat | [Engine](engine.md) |
| Voo, passada, exportação e intro | Motion | [Motion](motion.md) |
| Xbox, teclado e ações de mods | Input / Compat | [Input](input.md) |
| Regressão, revisão e build | QA / Build / Sentinel | [Qualidade](quality.md) |
| Seleção de skill de terceiros | Scout / Sentinel | [Catálogo externo](external.md) |

Exemplo: para corrigir o moonwalk do lobo, acione Motion com [skill-base](../dragon-motion/SKILL.md) e apenas [locomoção](motion.md#dragon-animal-locomotion). Se não houver exportação, não carregue pipeline GLB. Se for somente análise, não altere app nem dispare CI.
