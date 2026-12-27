import pathlib,json
B=pathlib.Path(__file__).parent;qa=B/'profileqa';d=qa/'game/data/asset_profiles';idx=json.load(open(d/'index.json'))
p=json.load(open(B/'corrected/profile_additions.json'))['records']
for k in ['HUT','FOD']:
 f=d/(k+'.json');doc=json.load(open(f));new={id:r for id,r in p.items() if id.startswith(k+'-')}
 assert not set(new)&set(doc['records']);doc['records'].update(new);idx['counts'][k]=len(doc['records'])
 f.write_text(json.dumps(doc,ensure_ascii=False,indent=2)+'\n')
idx['primary_count']+=len(p);(d/'index.json').write_text(json.dumps(idx,indent=2)+'\n')
rows=[]
for k,count in idx['counts'].items():
 doc=json.load(open(d/(k+'.json')));assert len(doc['records'])==count
 for id,r in doc['records'].items():rows.append([id,r['name'],r['category'],str(r.get('era',''))])
rows.sort(key=lambda row:(row[1].casefold(),row[0]));assert len(rows)==idx['primary_count']+idx['age_variant_count']
(d/'search_index.json').write_text(json.dumps({'schema':1,'rows':rows},ensure_ascii=False,separators=(',',':'))+'\n')
bindings=qa/'game/data/resource_icon_bindings.json';v=json.load(open(bindings));new=json.load(open(B/'corrected/icon_additions.json'))
for key in ['packs','assets','resources']:
 assert not set(v[key])&set(new[key]);v[key].update(new[key])
bindings.write_text(json.dumps(v,indent=2)+'\n')
(qa/'new_ids.json').write_text(json.dumps(list(p))+'\n')
(qa/'project.godot').write_text('config_version=5\n[application]\nconfig/name="Civilian appliance isolated profile QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
