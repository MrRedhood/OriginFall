#!/usr/bin/env python3
"""Measure Android-target resource PCK/ZIP delta, not an APK or physical FPS."""
from pathlib import Path
import sys,json,subprocess,zipfile,hashlib
project=Path(sys.argv[1]).resolve();manifest=Path(sys.argv[2]);out=Path(sys.argv[3]).resolve();out.mkdir(parents=True,exist_ok=True)
rows=json.loads(manifest.read_text())['records']
reg=[f'res://animal_assets/regular/{Path(r["original_repository_path"]).name}' for r in rows]
close=[f'res://animal_assets/close/{Path(r["repository_path"]).name}' for r in rows]
presets=[]
for i,files in enumerate([reg,reg+close]):
 name=['Regular baseline resources','Regular plus close resources'][i]
 presets.append(f'''[preset.{i}]
name="{name}"
platform="Android"
runnable=false
dedicated_server=false
custom_features=""
export_filter="resources"
export_files=PackedStringArray({', '.join(json.dumps(x) for x in files)})
include_filter=""
exclude_filter=""
export_path=""
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.{i}.options]
custom_template/debug=""
custom_template/release=""
gradle_build/use_gradle_build=false
gradle_build/min_sdk="24"
architectures/armeabi-v7a=false
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
package/signed=false
package/unique_name="com.originfall.livestockclosecost"
package/name="OriginFall livestock close resource measurement"
''')
# This program is for isolated QA only, never overwrite a real export preset.
cfg=project/'export_presets.cfg';assert not cfg.exists()
cfg.write_text('\n'.join(presets))
sizes={}
for name,label in [('Regular baseline resources','regular'),('Regular plus close resources','with_close')]:
 for ext in ('pck','zip'):
  f=out/f'{label}_android_resources.{ext}'
  with (out/f'{label}_{ext}.log').open('w') as log:
   subprocess.run(['godot','--headless','--path',str(project),'--export-pack',name,str(f)],stdout=log,stderr=subprocess.STDOUT,check=True)
  assert f.is_file();sizes[f'{label}_{ext}_bytes']=f.stat().st_size
with zipfile.ZipFile(out/'with_close_android_resources.zip') as zp:
 entries=[x for x in zp.infolist() if x.filename.endswith('.etc2.ctex')]
 close_entries=[x for x in entries if any(Path(r['repository_path']).stem+'_' in x.filename for r in rows)]
 assert len(close_entries)==9 and all(x.file_size>0 for x in close_entries)
with zipfile.ZipFile(out/'regular_android_resources.zip') as zb:
 assert not any(any(Path(r['repository_path']).stem+'_' in p for r in rows) for p in zb.namelist())
r={'schema':1,'scope':'Measured Godot Android resource target PCK/ZIP, six GLBs vs three original regular GLBs; not APK size, load RAM or phone FPS.',
'api_minimum_preset':24,'sizes':sizes,'pck_delta_bytes':sizes['with_close_pck_bytes']-sizes['regular_pck_bytes'],'zip_delta_bytes':sizes['with_close_zip_bytes']-sizes['regular_zip_bytes'],'actual_close_etc2_entries':[{'name':x.filename,'uncompressed_bytes':x.file_size,'zip_compressed_bytes':x.compress_size} for x in close_entries]}
(out/'cost_report.json').write_text(json.dumps(r,indent=2)+'\n');print('LIVESTOCK_RESOURCE_COST',r['pck_delta_bytes'],r['zip_delta_bytes'],'actual9 ETC2')
