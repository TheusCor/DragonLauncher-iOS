# Engine: JVM, JNI/JIT, ANGLE/Metal, Rust e térmica

## dragon-jvm-runtime
- Fixe versão Minecraft/loader/Java, arquitetura e SHA. Compare Java 8/Forge 1.7.10 e Java 17/1.20.1 separadamente; não extrapole para Java 21.
- Localize a primeira falha: carregador, JVM, natives/JNI, renderização ou mod. Use logs e um perfil descartável; preserve ABI e caminhos de dados.

## dragon-jit-jni
- Registre configuração, comportamento e sinais observados sem presumir que falha gráfica é JIT. Em alteração autorizada, confira carregamento de natives, assinatura, vida útil de referências e estado de threads. Não mude política de assinatura nem trate uma execução como compatibilidade geral.

## dragon-angle-metal
- Verifique backend real, versão de ANGLE, versão do iOS e primeiro erro. Compare a cena e resolução sob condições iguais. Use [documentação upstream do ANGLE](https://github.com/google/angle/tree/main/doc); não troque backend em lote visual.

## dragon-rust-research
- Compare interoperabilidade JNI/C, toolchain iOS, licenças, compatibilidade de mods, esforço e forma de rollback. Entregue uma decisão documentada, sem reescrita não autorizada.

## dragon-thermal-optimization
- Dragon Boost isola resolução, cena, FPS, tempo de quadro, memória, temperatura/estado térmico e fonte de energia quando disponíveis. Compare sessão curta e longa com variáveis controladas; não prometa 60 FPS sem dados.
