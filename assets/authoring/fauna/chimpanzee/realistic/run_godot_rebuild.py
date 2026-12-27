import json,shutil,sys
from pathlib import Path
base=Path(__file__).resolve().parents[2];batch=Path(sys.argv[1]).resolve();g=json.loads((batch/'geometry_qa.json').read_text())
p=batch/'godotqa';(p/'game/scripts').mkdir(parents=True,exist_ok=True);(p/'game/data').mkdir(parents=True,exist_ok=True);(p/'animal_assets').mkdir(exist_ok=True)
source=base/'life_animals/project/game'
for f in ('animal_animation_presenter.gd','test_animal_animation_integration.gd'):shutil.copyfile(source/'scripts'/f,p/'game/scripts'/f)
shutil.copyfile(Path(__file__).with_name('test_rebuilt_subset.gd'),p/'game/scripts/test_rebuilt_subset.gd')
reg=json.loads((source/'data/animal_animation_bindings.json').read_text())
mobile=next(x for x in batch.glob('*.glb') if not x.name.endswith('_HQ.glb'));hq=next(batch.glob('*_HQ.glb'))
for aid in g['ids']:
 e=reg['animals'][aid];assert Path(e['path']).name==mobile.name
 e['sha256']=g['mobile_sha256']
 if aid in g.get('rig_upgrades',{}):
  u=g['rig_upgrades'][aid];e['bones']=g['mobile_meshes'][aid+'_R0']['bones'];e['native_clips']=sorted(set(e['native_clips'])|set(u['native_clips']))
  for semantic,clip in u['action_mapping'].items():
   e['actions'][semantic]={'kind':'native','clip':clip}
   e.get('unsupported_fallback',{}).pop(semantic,None)
   if semantic not in e['capabilities']:e['capabilities'].append(semantic)
(p/'game/data/animal_animation_bindings.json').write_text(json.dumps(reg))
shutil.copyfile(source/'data/animal_motion_library.json',p/'game/data/animal_motion_library.json')
for x in (mobile,hq):shutil.copyfile(x,p/'animal_assets'/x.name)
(p/'project.godot').write_text('[application]\nconfig/name="OriginFall realistic wildlife revision QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
(batch/'godot_test_spec.json').write_text(json.dumps({'ids':g['ids'],'hq_path':'res://animal_assets/'+hq.name}))
