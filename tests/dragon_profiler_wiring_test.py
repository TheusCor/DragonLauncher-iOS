from pathlib import Path
import re
def native(name):
    return (Path("Natives")/name).read_text()
surface=native('SurfaceViewController.m')
nav=native('SurfaceViewController+Navigation.m')
egl=native('egl_bridge.m')
session=native('DragonProfiler.h')
swap=egl.split('void pojavSwapBuffers() {')[1].split('\n}')[0]
assert swap.index("br_swap_buffers();") < swap.index("dragonCaptureEnabled") < swap.index("DragonBenchmarkRecord")
assert "CLOCK_MONOTONIC_RAW" in swap and "malloc" not in swap
assert "DragonBenchmarkReset(&dragonCapture)" in egl and "DragonBenchmarkSnapshot(&dragonCapture)" in egl
assert "dragonReportDuration:120]" in nav and "dragonReportDuration:1200]" in nav
assert "dragonReportDuration:0]" in nav and "dragonShareReport" in nav
for method in ('dragonApplicationWillResign:', 'viewWillDisappear:'):
    assert '[self dragonStopPerformance]' in surface.split('- (void)'+method)[-1].split('\n}')[0]
tick=surface.split('- (void)dragonTickPerformance {')[1].split('\n}')[0]
for guard in ('!isGrabbing','typing','!self.menuView.hidden','UIApplicationStateActive','dragonStopPerformance','elapsed<1.0'):
    assert tick.index(guard)<tick.index('[self.dragonProfiler collect:')
assert 'self.samples.count>=1800' in session and 'NSDataWritingAtomic' in session
assert 'NSURLSession' not in session and 'authData' not in session and 'getenv' not in session
assert 'DragonReports' in session and 'self.generation!=generation' in session
fields=set(re.findall(r'@"(\w+)":',session.split('[self.samples addObject:@{')[1].split('}];')[0]))
assert fields==set('seconds swaps intervals dropped p50_ms p95_ms p99_ms max_ms over50 over100 thermal memory_mib cpu_pct'.split())
print("Dragon Profiler wiring, privacy and lifecycle contracts passed")

assert 'Ver resultado' in nav and 'dragonShowReport' in nav and 'dragonShowReport' in surface
assert 'dragonProfiler.completedFile' in surface and 'dragonProfiler.summary' in surface
assert 'if(ok && final)' in session and 'DragonReportSummary(' in session
assert 'dragonReportDuration:120' in nav and 'dragonReportDuration:1200' in nav
assert 'dragonReportStatus' in nav.split('- (void)dragonSetMenuOpen:')[1].split('\n}')[0]
print("Dragon Performance result, completed export and menu integration passed")
