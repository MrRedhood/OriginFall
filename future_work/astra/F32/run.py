from pathlib import Path
import os
import subprocess
import tempfile

with tempfile.TemporaryDirectory() as tmp:
    work = Path(tmp)
    (work/'project.godot').write_text('config_version=5\n[input_devices]\npointing/emulate_mouse_from_touch=false\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
    (work/'hud.gd').write_bytes(Path(__file__).with_name('hud.gd').read_bytes())
    result = subprocess.run(['godot','--headless','--path',tmp,'-s','hud.gd'],cwd=tmp,
        env=dict(os.environ,HOME=tmp,XDG_DATA_HOME=tmp,XDG_CACHE_HOME=tmp,XDG_CONFIG_HOME=tmp),
        text=True, capture_output=True, timeout=30)
    expected = 'HUD safe_areas=5 controls=20 clicks=50 touches=20 failures=0'
    if result.returncode or 'ERROR:' in result.stderr or expected not in result.stdout:
        raise SystemExit(result.stderr + result.stdout)
    print('PASS', expected)
