import json,re,pathlib,hashlib,gzip
B=pathlib.Path(__file__).parent
sources={
'HUT':('legacy_priority_machinery/sources/originfall_household_utilities_sanitation_master_plan_001_HUT_000001_000142.md.gz','docs/infrastructure/households/originfall_household_utilities_sanitation_master_plan_001_HUT_000001_000142.md.gz','57ee5bd9d945d228ff1853274dc705df39e38fdd'),
'FOD':('legacy_priority_machinery/sources/originfall_food_production_cooking_consumption_master_plan_001_FOD_000001_000150.md.gz','docs/economy/food/originfall_food_production_cooking_consumption_master_plan_001_FOD_000001_000150.md.gz','ecf3746cf034f88f61e5402c9ee9f90e225d1b9b')
}
# Explicit source-specific silhouette/use; closed exteriors only.
rows=[
('HUT-000032','washer','Pearl-white front-load laundry cabinet, dark circular door lens, satin rim and small inert control strip.','Civilian appliance inventory at appliance stores, laundry/service facilities or exterior delivery staging.'),
('HUT-000034','dryer','Warm-gray laundry dryer cabinet with squared rounded opaque window, wide lower air-intake-like panel and upper controls.','Civilian textile drying appliance stock; distinct from the washer and outdoor clothesline.'),
('HUT-000035','dispenser','Wall-mount hygiene dispenser, ivory closed shell with muted teal level-view strip, dark nozzle fascia and rounded push surface.','Exterior public hygiene fixture or sealed retail stock; no consumable release simulated.'),
('HUT-000046','tap','Slim curved metal sensor tap with broad mounting base, dark sensing patch and closed spout.','Visible modern handwashing fixture stock, not an implemented water or sanitation system.'),
('HUT-000053','dishwasher','Brushed-steel rectangular dishwasher with full opaque door, horizontal recessed-looking grip and top indicator fascia.','Civilian household appliance delivery/display stock, distinct from an oven and wash basin.'),
('HUT-000072','leak','Low rounded-square white leak-sensor housing with narrow teal seam, dark indicator mark and sealed side surface.','Closed civilian utility monitoring hardware stock; no sensing, alarm or power behavior implemented.'),
('HUT-000078','meter','Blue and grey sealed utility meter casing with round top readout, closed side fittings and muted display marks.','Domestic water infrastructure hardware stock, distinct from pipes, valves and utility cabinets.'),
('HUT-000135','fridge','Tall pearl-grey domestic refrigerator with two asymmetric opaque doors, dark seam and discrete long handles.','Household cold-storage appliance retail and transported stock; not a refrigerated freight container or installed utility.'),
('HUT-000137','freezer','Low wide chest freezer with broad opaque hinged-looking lid, cream-grey shell, handle and bottom dark fascia.','Household freezer stock, distinct from tall upright domestic refrigerator and cold-chain transport boxes.'),
('HUT-000140','controller','Wall-mounted dark-framed smart utility display with shallow ivory rear enclosure and abstract nonfunctional screen marks.','Home utility controller stock, distinct from handheld phones and district power cabinets.'),
('FOD-000117','induction','Portable black glass-look induction countertop cooker with bevelled slate case, ring markings and small inert touch strip.','Civilian cooking equipment stock, distinct from cast-iron pan and traditional hearth.'),
('FOD-000119','microwave','Countertop silver microwave shell with dark opaque rectangular door window, side control column and long door grip.','Modern kitchen appliance display/transport stock; no heating or electromagnetic behavior implemented.'),
('FOD-000120','rice','Rounded cream rice-cooker body with dark sealed dome-lid, top handle, side lugs and simple decorative indicator panel.','Household or food-shop cooking appliance stock; no recipe output or heat simulation.'),
('FOD-000121','processor','Short appliance plinth with squat closed smoked-plastic bowl, side handle and capped upper column.','Civilian food preparation equipment stock, distinct from tall blender; no exposed or moving blades.'),
('FOD-000122','blender','Tall tapered frosted-look pitcher with closed lid, prominent handle and dark compact control base.','Civilian beverage-preparation appliance stock, distinct from food processor and physical fruit press; no exposed or moving blades.')
]
register=pathlib.Path('overnight_profiles/catalog_audit_repo/completed assets.md').read_text()
assert len(re.findall(r'^\| ✅ \| ',register,re.M))==4011
out=[]
for id,shape,description,use in rows:
 assert not re.search(r'^\| ✅ \| '+id+r' \|',register,re.M),id
 local,path,git=sources[id.split('-')[0]]
 b=pathlib.Path(local).read_bytes(); assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()==git
 raw=gzip.decompress(b).decode()
 heading=re.search(r'^### '+id+r' — (.+)$',raw,re.M); assert heading,id
 finish=raw.find('\n### ',heading.end())
 excerpt=raw[heading.start():finish if finish>=0 else len(raw)]
 # Record only actual original heading and first system/era row for identity context.
 system=next((x[2:].strip() for x in excerpt.splitlines() if 'System / era:' in x or 'Technology tier:' in x), '')
 out.append(dict(id=id,shape=shape,name=heading.group(1),source=path,source_git_blob_sha=git,source_heading=heading.group(0),source_era_line=system,design_description=description,use=use,checked_register_count=4011))
(B/'catalog.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n')
print([(x['id'],x['name'],x['source_era_line']) for x in out])
