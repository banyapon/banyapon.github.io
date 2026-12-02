"""Run with Blender: blender -b --python build_level.py."""
import runpy
import sys
from pathlib import Path
base = Path(__file__).resolve().parent
extra = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
sys.argv = ['build_zone.py', '--', '--config', str(base/'kit-config.json'), *extra]
runpy.run_path(str(base.parent/'procedural/build_zone.py'), run_name='__main__')
