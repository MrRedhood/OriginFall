import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*INF_000001_000128.md.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='d12b7c63071efce01825598d18aaa33b1895ff7d';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='e710b2788c07936b343a341366ac2f052fcfc9b5e26a1fec71b142d311303d7d';s=raw.decode();a=list(re.finditer(r'^####\s+(INF-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==128
new={118,119,121,123}
alias={}
host={
110:('ENG-000070;BLD-000777','Existing neutral canopy and road maintenance workshop exterior; service plaza composition pending.'),
111:('ENG-000076;ENG-000079;ENG-000093','Existing inert charging pedestal/overhead exterior/canopy candidates; freight hub placement and charging operation unimplemented.'),
112:('ENG-000070;BLD-000735','Generic neutral canopy and opaque storage shell candidates only; no hydrogen apparatus, transport or refueling design.'),
113:('BLD-000787;BLD-000770','Existing closed freight storage and terminal building shells; robotic equipment and operation excluded.'),
114:('BLD-000770;INF-000104','Generic terminal shell and modular exterior loading facade; automated pod systems excluded.'),
116:('BLD-000766;INF-000052','Existing rail terminal and speculative grooved guideway art references only; no pressure/vacuum equipment or transport mechanics.'),
117:('ENG-000047;BLD-000691','Generic closed service cabinet and utility building only; no pumps, pressure/vacuum systems or technical equipment.'),
120:('INF-000118;INF-000119','Platform shell and closed facade visual candidates; actual seafloor/underwater terrain, placement and operation pending.'),
122:('BLD-000760;BLD-000734','Generic opaque orbital freight and closed storage-shell candidates only; no propellant equipment or operation.'),
124:('BLD-000760;INF-000121','Generic orbital cargo building and speculative ring silhouette; asteroid terrain and mining/cargo operation pending.'),
125:('INF-000076;BLD-000780','Existing closed civilian hangar and generic orbital maintenance building exterior; offworld location placement pending.'),
126:('ENG-000076;ENG-000081;INF-000076','Existing inert pedestal, closed kiosk and shelter exterior reference; rover charging and terrain placement unimplemented.'),
127:('BLD-000760;BLD-000770','Generic orbital cargo and transfer building shells; staging-site composition pending.'),
128:('ENG-000037;ENG-000038','Existing speculative panel-wing and shallow-dish visual families, future host composition pending; no RF, navigation or communication system.')}
terrain={}
hidden={115:('INF-000019','Underground freight tunnel remains hidden; road portal exterior shape is a reference only. No tunnel interior or routing.')}
with open('infrastructure_visual_audit_005.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_visual_brief','canonical_android','status','existing_visual_id','decision'])
 for i,m in enumerate(a[109:128],109):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start() if i+1<len(a) else len(s)];visual=re.search(r'\*\*Original visual design:\*\* ([^\n]+)',body).group(1);android=re.search(r'\*\*Android assets:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct inert exterior visual module only. R0/R1 mesh alternatives, R2 transparent map symbol, no structural design or route logic.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  elif n in host:status='EXISTING_HOST_OR_COMPOSITE';ref,why=host[n]
  elif n in terrain:status='HOST_TERRAIN_PENDING';ref,why=terrain[n]
  else:assert n in hidden;status='HOST_HIDDEN_PENDING';ref,why=hidden[n]
  if n in {112,113,116,117,122,124}:visual='Generic opaque civilian exterior host only; no operational or technical appearance reproduced.'
  if n in new:why='Distinct original fictional civilian exterior silhouette only. No functional buoyancy, pressure, docking, propulsion, manufacturing or engineering design.'
  w.writerow([m.group(1),m.group(2),visual,android,status,ref,why])
print('Exact 128 INF profiles verified. Profiles 110–128 classified.')
