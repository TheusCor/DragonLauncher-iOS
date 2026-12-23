from pathlib import Path
import json,sys,tempfile
sys.path.insert(0,"scripts")
from dragon_report import read_report
from dragon_events_test import doc,row
with tempfile.TemporaryDirectory() as t:
    path=Path(t)/"capture.json"
    for cap,valid in [(45,True),(30,True),(0,True),(60,False),(False,False)]:
        path.write_text(json.dumps(dict(doc,revision="P9",samples=[dict(row,cap_fps=cap,paced_ms=1)])))
        try: read_report(path)
        except ValueError: assert not valid
        else: assert valid
s=Path('Natives/SurfaceViewController.m').read_text()
e=Path('Natives/egl_bridge.m').read_text()
assert 'DragonSetFrameCap(_dragonCurrentCap=0)' in s.split('dragonApplicationWillResign:(NSNotification *)note {')[1]
assert 'DragonPaceGame(capture)' in e and 'if(pthread_main_np())return;' in e
assert e.index('DragonPaceGame(capture)') < e.index('entry=clock_gettime') < e.index('br_swap_buffers();')
assert 'nanosleep(&delay,NULL)' in e and 'if(!wait)return;' in e
assert 'isGrabbing && self.menuView.hidden' in s and 'isEqualToString:@"abba"])?_dragonHeat.cap:0' in s
assert 'DragonPointerPulse(self.mousePointerView)' in s and 'DragonPointerPulse(self.cursor)' in Path("Natives/input/DragonNativeGamepad.m").read_text()
assert 'dragonClickFeedback' in Path('Natives/input/ControllerInput.m').read_text()
print("P9 thermal recording and cursor integration passed")
