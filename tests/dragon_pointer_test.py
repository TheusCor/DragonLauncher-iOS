"""Check the cursor preference, origin, motion and touch isolation contracts."""
from pathlib import Path
import os
import subprocess
import tempfile

header = Path("Natives/input/DragonSelectionDot.h").read_text()
size = header[header.index("static inline int DragonPointerSize"):header.index("static inline int DragonPointerDiameter")]
with tempfile.TemporaryDirectory() as tmp:
    subprocess.run([os.environ.get("CC", "cc"), "-std=c11", "-Wall", "-Wextra", "-Werror",
                    "-x", "c", "-", "-o", tmp + "/size"], check=True, text=True, input=size + """
#include <assert.h>
#include <limits.h>
int main(void) {
    for (int d = -100; d <= 100; ++d)
        assert(DragonPointerSize(d) == (d == 12 || d == 20 ? d : 16));
    assert(DragonPointerSize(LONG_MIN) == 16 && DragonPointerSize(LONG_MAX) == 16);
}
""")
    subprocess.run([tmp + "/size"], check=True)
assert "ring.bounds = CGRectMake(-radius, -radius, diameter, diameter)" in header
assert "ring.center = CGPointZero" in header and "CGRectMake(-5, -5, 10, 10)" in header
assert "pointer.frame =" not in header and "pointer.center =" not in header
assert "ring.userInteractionEnabled = NO" in header and "dot.userInteractionEnabled = NO" in header
assert "weakObjectsHashTable" in header and "DragonSizeRing(ring, size)" in header
assert "UIAccessibilityIsReduceMotionEnabled()" in header and "ring.layer addAnimation:" in header
assert header.count("org.theuscor.dragonlauncher.pointerDiameter") == 2
print("P9 cursor sizing, origin, touch and motion contracts passed")
