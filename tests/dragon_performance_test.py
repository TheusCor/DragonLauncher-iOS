from pathlib import Path
s=Path("Natives/SurfaceViewController.m").read_text()
e=Path("Natives/egl_bridge.m").read_text()
n=Path("Natives/SurfaceViewController+Navigation.m").read_text()
p=Path("Natives/PLPreferences.m").read_text()
assert "br_swap_buffers();" in e and "atomic_fetch_add_explicit(&dragonPerfSwaps" in e
assert "atomic_load_explicit(&dragonPerfCounting" in e
assert "elapsed<1.0" in s and "delta/elapsed" in s and "TASK_VM_INFO" in s and "phys_footprint" in s
assert "NSProcessInfo.processInfo.thermalState" in s and "dragonStopPerformance" in s
assert "DragonPerformanceSetCounting(false)" in s and "self.dragonPerformanceLabel.userInteractionEnabled=NO" in s
assert '@"dragon_performance_monitor": @NO' in p and "Dragon Performance" in n
assert "dragonRefreshPerformanceVisibility" in n and "return 8;" in n
print("Dragon Performance opt-in swap counter, process footprint and thermal state source checks passed")
