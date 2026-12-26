import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*VEH_000001_000144.md.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='e0135e7a9ce424fe8f81e4d14f4e92d5f52448a2';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='20a4f005c40108c0e2fa45bce3c6b33ab647763d5607e88346e02dbb9b45badd';s=raw.decode();a=list(re.finditer(r'^###\s+(VEH-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==144
with open('vehicle_visual_audit_002.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_category_era','canonical_visual_brief','canonical_android','status','existing_visual_id','decision'])
 for i,m in enumerate(a[10:20],10):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()];family=re.search(r'\*\*Category / historical tier:\*\* ([^\n]+)',body).group(1);visual=re.search(r'\*\*Original exterior and silhouette:\*\* ([^\n]+)',body).group(1);android=re.search(r'\*\*Android asset plan:\*\* ([^\n]+)',body).group(1)
  why='Distinct standalone civilian exterior vehicle morphology, no rider/animal or actual mechanics. Existing scenery props are not independent vehicle meshes. R0/R1 and map route token only.'
  if n in (11,12,13,14):why+=' Distinct frame and cargo/tire/handlebar/housing silhouette compared with prior VEH-000010; not a material-only copy.'
  if n in (15,16,17):why+=' Distinct three-wheel cargo/recumbent/canopy silhouette; sealed battery-like and panel art is inert, no actual motor, wiring or mechanism.'
  if n==18:why+=' Tapered V-shaped trailing poles and hide webbing differ from VEH-000001 litter and VEH-000002 flat parallel-runner sledge; animal host pending.'
  if n==19:why+=' Independent paired pannier/hide-saddle visual accessory only; donkey animal body, fit and rig not implemented or counted here.'
  if n==20:why+=' Distinct tall heavy plank box and long decorative drawbar/yoke silhouette compared with VEH-000006 human-pulled handcart and embedded wagon scenery BLD-000156; no animal or functional attachment.'
  w.writerow([m.group(1),m.group(2),family,visual,android,'NEW_VISUAL_PENDING','',why])
print('Exact 144 source headings verified; profiles 011–020 reviewed.')
