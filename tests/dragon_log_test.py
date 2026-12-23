"""Verify log data-source and visibility contracts without depending on UIKit."""
from pathlib import Path

source = Path('Natives/PLLogOutputView.m').read_text()


def method(signature):
    return source.split('\n' + signature, 1)[1].split('\n}', 1)[0]


add = method('+ (void)_appendToLog:')
assert 'line.length == 0' in add and '[logLines addObject:line]' in add
assert all(k not in add for k in ['logTableView', 'UIView', 'NSIndexPath', 'hidden', 'dragonSyncLog'])
incoming = method('+ (void)appendToLog:')
assert 'dispatch_get_main_queue()' in incoming
assert '[self _appendToLog:line];\n        }\n        if (!current.navController.view.hidden) [current dragonSyncLog];' in incoming
assert incoming.count('dragonSyncLog') == 1
opening = method('- (void)actionToggleLogOutput')
assert opening.index('if (self.navController.view.hidden) [self dragonSyncLog]') < opening.index('self.navController.view.hidden = NO')
assert 'dispatch_group_leave(fatalExitGroup)' in opening
assert 'return self.displayedRows;' in method('- (NSInteger)tableView:')
sync = method('- (void)dragonSyncLog {')
assert 'count == self.displayedRows + 1' in sync
assert 'self.displayedRows == count || !count' in sync
assert sync.index('self.displayedRows = count') < sync.index('insertRowsAtIndexPaths:')
assert sync.index('reloadData') < sync.index('scrollToRowAtIndexPath:')
assert 'indexPathForRow:count - 1' in sync
assert 'UIView.animationsEnabled' not in source
clear = method('- (void)actionClearLogOutput')
assert clear.index('removeAllObjects') < clear.index('self.displayedRows = 0') < clear.index('reloadData')
fatal = method('+ (BOOL)handleExitCode:')
assert fatal.index('[current actionToggleLogOutput]') < fatal.index('if (canAppendToLog)')
assert 'actionShareLatestlog' in fatal and 'lines.count - 100' in fatal
assert fatal.index('[self _appendToLog:lines[i]]') < fatal.index('[current dragonSyncLog]')
assert 'latestlog.txt' in method('- (void)actionShareLatestlog')
print("P9 log retention, deferred table sync, clear and fatal paths verified")
