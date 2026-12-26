import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*INF_000001_000128.md.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='d12b7c63071efce01825598d18aaa33b1895ff7d';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='e710b2788c07936b343a341366ac2f052fcfc9b5e26a1fec71b142d311303d7d';s=raw.decode();a=list(re.finditer(r'^####\s+(INF-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==128
new={24,25,26,27,28,30,31,32,33,36}
alias={34:('WTR-000067','Existing gravity-fed aqueduct exterior crossing family; no additional aqueduct primary or operation.')}
host={29:('INF-000018','Verified elevated concrete roadway shell/deck reference; bridge abutment placement candidate, no new duplicate deck.')}
terrain={35:('INF-000018','Wildlife overpass needs terrain and vegetation host; no completed overpass site, no fixed extra road mesh.')}
with open('infrastructure_visual_audit_002.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_visual_brief','canonical_android','status','existing_visual_id','decision'])
 for i,m in enumerate(a[23:36],23):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()];visual=re.search(r'\*\*Original visual design:\*\* ([^\n]+)',body).group(1);android=re.search(r'\*\*Android assets:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct inert exterior visual module only. R0/R1 mesh alternatives, R2 transparent map symbol, no structural design or route logic.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  elif n in host:status='EXISTING_HOST_OR_COMPOSITE';ref,why=host[n]
  else:assert n in terrain;status='HOST_TERRAIN_PENDING';ref,why=terrain[n]
  w.writerow([m.group(1),m.group(2),visual,android,status,ref,why])
print('Exact 128 INF profiles verified. Profiles 024–036 classified.')
