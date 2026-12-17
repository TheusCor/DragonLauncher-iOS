from pathlib import Path
surface = Path('Natives/SurfaceViewController.m').read_text()
native = Path('Natives/input/DragonNativeGamepad.m').read_text()
dot = Path('Natives/input/DragonSelectionDot.h').read_text()
assert 'vertical,sign,keyboard,v.superview==current.superview' in native
assert 'DragonInstallSelectionDot(self.mousePointerView)' in surface
assert 'DragonInstallSelectionDot(self.cursor)' in native
assert 'CGRectMake(-5, -5, 10, 10)' in dot and 'pointer.clipsToBounds = NO' in dot
assert 'X editar' in surface and 'GLFW_GAMEPAD_BUTTON_X focusedView:press.view' in surface
assert 'if(!self.commandsOpen||self.editingFavorite>=0)return;' in surface
assert 'self.favorites[self.editingFavorite]=self.favoriteDraft.copy' in surface
assert 'self.editingFavorite=-1;self.favoriteDraft=nil;self.commandsOpen=YES' in surface
print('R17 keyboard, favorites and cursor wiring passed')
