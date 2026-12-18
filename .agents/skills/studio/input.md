# Input: Xbox, teclado e mods

## dragon-xbox-gamepad
- Consulte [GCController](https://developer.apple.com/documentation/gamecontroller/gccontroller) e confirme o perfil real; trace botão → evento → ação. Verifique primeiro press e último release, combos com modificadores, conflito com botão de sistema, desconexão e retorno à tela.
- Preserve NONE, favoritos, modo mouse/seleção e perfis existentes. Compare menu e gameplay no iPhone 15 com controle Xbox.

## dragon-keyboard-navigation
- Use uma grade de teste para validar esquerda/direita e cima/baixo, bordas de linha, foco e retorno da modal. Confira enviar/apagar e o atalho de abrir teclado sem duplicar eventos. Não force teclado do iOS quando o overlay já tem foco.

## dragon-mod-control-mapping
- Separe perfil vanilla, ações do mod e mapeamento do usuário. Confira detecção, rótulo, tecla opcional e duplicidades. Verifique Forge/DBC em cópia descartável antes de qualquer mundo compartilhado; preserve a funcionalidade universal.
