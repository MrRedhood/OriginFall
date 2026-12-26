import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*INF_000001_000128.md.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='d12b7c63071efce01825598d18aaa33b1895ff7d';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='e710b2788c07936b343a341366ac2f052fcfc9b5e26a1fec71b142d311303d7d';s=raw.decode();a=list(re.finditer(r'^####\s+(INF-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==128
new={37,44,45,46,49,52,59,60,61,62}
alias={
54:('BLD-000067','Existing canoe/river landing exterior; no second fixed platform.'),
56:('BLD-000065','Existing small timber fishing jetty exterior.'),
57:('BLD-000065','Existing small fishing pier/jetty silhouette; scale and attached host layout pending.')}
host={
38:('INF-000036','Verified rail and sleeper art family; wider rail line visual placement/scale/material variant pending.'),
39:('INF-000036','Rail loop is a future joined route composition, not a unique standalone rail shape.'),
40:('INF-000036','Freight siding is future rail route composition; no track switching functionality.'),
41:('BLD-000756;INF-000036','Existing loading depot and rail strip, freight yard arrangement pending.'),
42:('BLD-000776;INF-000036','Existing rail maintenance workshop and route module, depot site composition pending.'),
43:('BLD-000766;INF-000049','Existing transfer terminal and exterior stop shelter reference, full passenger site not authored.'),
48:('BLD-000766','Existing terminal shell reference, future metro entrance and underground layout pending.'),
50:('INF-000036','Existing rail and sleeper visual family; high-speed capability and route composition not modeled.'),
51:('BLD-000766;INF-000049','Existing transfer terminal and shelter reference; high-speed terminal composition pending.'),
53:('BLD-000766;INF-000052','Existing terminal shell and future-style guideway exterior, station placement pending.'),
58:('BLD-000065;INF-000026','Existing small jetty and pontoon-style deck references; dock layout pending.')}
terrain={55:('BLD-000067','Canoe beach is terrain-dependent shoreline landing, existing platform reference only.')}
hidden={47:('INF-000019','Metro tunnel concealed under terrain; existing road portal silhouette is only a reference, no metro interior.')}
with open('infrastructure_visual_audit_003.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_visual_brief','canonical_android','status','existing_visual_id','decision'])
 for i,m in enumerate(a[36:62],36):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()];visual=re.search(r'\*\*Original visual design:\*\* ([^\n]+)',body).group(1);android=re.search(r'\*\*Android assets:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct inert exterior visual module only. R0/R1 mesh alternatives, R2 transparent map symbol, no structural design or route logic.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  elif n in host:status='EXISTING_HOST_OR_COMPOSITE';ref,why=host[n]
  elif n in terrain:status='HOST_TERRAIN_PENDING';ref,why=terrain[n]
  else:assert n in hidden;status='HOST_HIDDEN_PENDING';ref,why=hidden[n]
  if n==45:why='Distinct inert exterior barrier/sign module; road/rail host composition required (INF014/INF036), no real traffic control.'
  if n==61:why='New tapered lighthouse tower shell and opaque upper room; existing LGT034 lantern may attach later and is not duplicated or simulated.'
  w.writerow([m.group(1),m.group(2),visual,android,status,ref,why])
print('Exact 128 INF profiles verified. Profiles 037–062 classified.')
