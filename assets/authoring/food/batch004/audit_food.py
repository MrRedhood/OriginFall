import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('../food001').glob('*.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='ecf3746cf034f88f61e5402c9ee9f90e225d1b9b';s=gzip.decompress(b).decode()
a=list(re.finditer(r'^###\s+(FOD-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==150
new={125,132,136,147}
compound={
127:('BLD-000031 + FOD-000005/FOD-000110','Existing exterior hearth and suitable cookware can visually represent communal water boiling, without duplicate primary, actual placement or water safety claim.'),
128:('BLD-000031 + FOD-000005','Existing hearth/pot can represent external herbal infusion setup; ingredients, recipe and actual placement remain separate.'),
131:('FOD-000094 + FOD-000113','Existing market kiosk/counter and representative external grinder can visually compose coffee grinding kiosk where era appropriate. Grinder mechanism and placement not implemented.'),
148:('FOD-000099 + FOD-000090','Existing neutral field-food trailer and storage cabinet, conditional emergency-use composition; independent off-grid requirements not implied.'),
150:('FOD-000082 + FOD-000090/FOD-000099','Existing cargo/storage/cooking modules as visual candidates for compatible land expedition equipment; do not imply orbital/vacuum/space suitability or actual expedition systems.')}
pending={
129:('','No exact verified Tea Preparation House exterior host established.'),
130:('','No exact verified Coffee Roasting House exterior host established.'),
133:('','No exact verified Juice Pasteurization Plant exterior host established; fruit press equipment alone is not pasteurization.'),
140:('','No exact verified Precision Fermentation Food Plant exterior host established.'),
141:('','No exact verified Cultivated-Protein Processing Facility exterior host established.'),
142:('','No exact verified Algae Food Processing Unit exterior host established.'),
145:('','No exact verified planetary greenhouse packing host established; do not imply extraterrestrial greenhouse or industrial readiness.')}
abstract={
115:'Gas cooking range normally internal kitchen fixture; no exterior-visible unique asset required unless future outdoor design explicitly specifies one.',
116:'Electric hotplate normally countertop indoor fixture, UI/service operation only.',
117:'Induction cooker normally countertop indoor fixture, no extra clone of hotplate.',
118:'Convection oven internal kitchen appliance.',
119:'Microwave oven internal kitchen appliance.',
120:'Electric rice cooker internal kitchen appliance.',
121:'Food processor internal kitchen appliance.',
122:'Electric blender internal kitchen appliance.',
123:'Commercial dishwasher internal kitchen equipment.',
124:'Commercial deep fryer internal kitchen equipment. External stalls may reuse generic exterior service props, not claim installed fryer.',
126:'Smart multifunction cooking unit is an internal appliance, smart control/recipe UI logical.',
134:'Milk beverage kitchen internal service.',
135:'Soup broth station internal prep; outdoor cooking uses existing cookware and hearth assets.',
137:'Beverage bottling line internal factory process.',
138:'Rehydration drink preparation unit is an abstract safe preparation process; do not imply a specific treatment or recipe from a decorative object.',
139:'Vertical farm produce kitchen internal preparation/service function.',
143:'Closed-loop habitat galley internal to habitat, no explorable interior.',
144:'Orbital food preparation module is habitat-interior equipment, no independent exterior spacecraft or building asset implied.',
146:'Automated nutrient-balanced kitchen internal appliance/service.',
149:'Low-waste ingredient recovery kitchen internal processing function.'}
with open('food_profile_visual_audit_004.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_function','canonical_asset_spec','status','existing_visual_id','decision'])
 for i,m in enumerate(a[114:],114):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start() if i+1<len(a) else len(s)]
  fn=re.search(r'\*\*Function:\*\* ([^\n]+)',body).group(1);spec=re.search(r'\*\*Original Android 3D asset:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct exterior-visible object, no building interior, resource, technical function or gameplay. '
  elif n in compound:status='EXISTING_HOST_OR_COMPOSITE';ref,why=compound[n]
  elif n in abstract:status='ABSTRACT_INTERNAL_UI_ONLY';ref='';why=abstract[n]
  elif n in pending:status='HOST_VISUAL_PENDING';ref,why=pending[n]
  else:raise AssertionError(n)
  if n==132:why+='Portable lever press is distinct from prior FOD025 screw press; pending industrial BLD004766–004770 Fruit Juice Presses host family is not completed or duplicated.'
  if n==136:why+='First representative fountain exterior; future MOB-001491–001500 and MOB-005181–005190 are reuse candidates pending climate/capacity validation, not counted here; WTR108 community kiosk is a different host.'
  if n==147:why+='Representative exterior collector and storage/cooking module; no focus, energy or thermal engineering specifications.'
  w.writerow([m.group(1),m.group(2),fn,spec,status,ref,why])
print('Final 36 FOD115–150 reviewed:',len(new),len(compound),len(abstract),len(pending))
