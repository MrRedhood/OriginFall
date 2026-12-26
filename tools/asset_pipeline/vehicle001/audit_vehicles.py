import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*VEH_000001_000144.md.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='e0135e7a9ce424fe8f81e4d14f4e92d5f52448a2';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='20a4f005c40108c0e2fa45bce3c6b33ab647763d5607e88346e02dbb9b45badd';s=raw.decode();a=list(re.finditer(r'^###\s+(VEH-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==144
with open('vehicle_visual_audit_001.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_category_era','canonical_visual_brief','canonical_android','status','existing_visual_id','decision'])
 for i,m in enumerate(a[:10]):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()];family=re.search(r'\*\*Category / historical tier:\*\* ([^\n]+)',body).group(1);visual=re.search(r'\*\*Original exterior and silhouette:\*\* ([^\n]+)',body).group(1);android=re.search(r'\*\*Android asset plan:\*\* ([^\n]+)',body).group(1)
  why='Distinct standalone civilian exterior vehicle morphology, no rider/animal or actual mechanics. Existing scenery props are not independent vehicle meshes. R0/R1 and map route token only.'
  if n in (5,6):why+=' Existing BLD-000156 has outdoor wagon/craft props integrated in building shell, not a standalone single-wheel wheelbarrow or two-wheel cargo handcart; no exact mesh duplicate.'
  if n==10:why+=' Existing ENG-000149 verified stationary bicycle-shaped generator on base with closed accessory, distinct from freestanding diamond-frame cycle.'
  w.writerow([m.group(1),m.group(2),family,visual,android,'NEW_VISUAL_PENDING','',why])
print('Exact 144 source headings verified; first 10 reviewed.')
