import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*INF_000001_000128.md.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='d12b7c63071efce01825598d18aaa33b1895ff7d';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='e710b2788c07936b343a341366ac2f052fcfc9b5e26a1fec71b142d311303d7d';s=raw.decode();a=list(re.finditer(r'^####\s+(INF-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==128
new={3,4,10,11,14,16,18,19,21,23}
alias={5:('BLD-000038','Existing packed-earth dirt road strip with ruts; terrain stitching/routing pending.'),22:('BLD-000039','Existing timber footbridge exterior; no new bridge geometry.')}
host={6:('BLD-000038','Same rural road-strip family, gravel surface/material variation and terrain attachment pending.'),7:('INF-000004','Same modular stone street family; cobblestone texture/size variant requires material authoring, not primary duplicate.'),12:('INF-000004','Stone-paver street geometry reference; brick color and pattern/material state pending, not a separate shape.'),13:('BLD-000038;INF-000004','Road strip/stone surface references; macadam layered visual texture pending.'),15:('INF-000014','Paved road module reference; concrete material, arterial width and lane composition pending.'),17:('INF-000014;INF-000016','Existing paved road and central median modules, highway composition including route edges pending.'),20:('INF-000014;INF-000016;ENG-000076','Existing paved route/median components and sealed charging pedestal; futuristic host design pending, no autonomous traffic.' )}
terrain={1:('BLD-000038','Animal trail is terrain-blended path, not a fixed structure; dirt road reference only.'),2:('BLD-000038','Narrow footpath requires terrain-conforming material and route width, not another rigid road mesh.'),8:('INF-000014;BLD-000038','Mountain turns require generated terrain-conforming route; existing strips are visual reference only.'),9:('BLD-000038','Caravan track depends on dune/terrain path material, not a fixed standalone asset.')}
with open('infrastructure_visual_audit_001.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_visual_brief','canonical_android','status','existing_visual_id','decision'])
 for i,m in enumerate(a[:23]):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()];visual=re.search(r'\*\*Original visual design:\*\* ([^\n]+)',body).group(1);android=re.search(r'\*\*Android assets:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct inert exterior visual module only. R0/R1 mesh alternatives, R2 transparent map symbol, no structural design or route logic.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  elif n in host:status='EXISTING_HOST_OR_COMPOSITE';ref,why=host[n]
  else:assert n in terrain;status='HOST_TERRAIN_PENDING';ref,why=terrain[n]
  w.writerow([m.group(1),m.group(2),visual,android,status,ref,why])
print('Exact 128 INF profiles verified. First 23 classified.')
