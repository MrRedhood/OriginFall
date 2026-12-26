import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*INF_000001_000128.md.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='d12b7c63071efce01825598d18aaa33b1895ff7d';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='e710b2788c07936b343a341366ac2f052fcfc9b5e26a1fec71b142d311303d7d';s=raw.decode();a=list(re.finditer(r'^####\s+(INF-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==128
new={63,76,77,79,82,89,94,97,104,109}
alias={
64:('WTR-000084','Existing canal lock/gate exterior; no repeat asset or hydraulic/navigation operation.'),
81:('BLD-000768','Existing air cargo transfer terminal exterior, no extra terminal model.'),
95:('BLD-000045','Existing threshing floor exterior, no duplicate yard.'),
101:('BLD-000131','Existing log sorting yard exterior, no duplicate timber yard.'),
105:('BLD-000787','Existing road freight storage hub exterior, representative distribution warehouse.')}
host={
66:('BLD-000764;BLD-000162','River transfer building and general gathering site references; no river dredging machine or process.'),
67:('BLD-000755;FOD-000082','Existing ship loading depot and freight-container exterior; port composition pending.'),
68:('BLD-000755;BLD-000541;INF-000097','Ship loading depot, grain storage and new elevator exterior components; complete port layout pending.'),
69:('BLD-000755;BLD-000734','Generic opaque cargo and closed storage exterior hosts only; no fuel or tanker equipment.'),
70:('BLD-000765;BLD-000067','Existing ship transfer terminal and small landing exterior references; passenger site layout pending.'),
71:('BLD-000065;INF-000026','Existing jetty and pontoon deck exterior visual family; marina/shore placement pending.'),
72:('BLD-000810;BLD-000603;LGT-000099','Existing care shelter, coastal landing and inert rescue light visual candidates; no rescue service operation.'),
78:('INF-000014;INF-000077;LGT-000062','Existing paved surface and abstract runway visual, taxiway lighting visual; airport site not implemented.'),
80:('BLD-000768;INF-000079','Existing terminal shell and new tower shell reference; passenger airport layout pending.'),
83:('INF-000076;INF-000082;BLD-000810','Existing/new civilian hangar, abstract pad and care shelter components; rescue-site composition pending.'),
84:('INF-000076;BLD-000778','Civilian hangar exterior and verified air maintenance workshop host; aircraft maintenance interior excluded.'),
85:('BLD-000734;BLD-000735','Generic opaque storage building shell candidates only; no fuels, equipment, processes or tank-farm design.'),
86:('ENG-000079;BLD-000758','Existing inert overhead pedestal and loading depot exterior references; no actual aircraft charging.'),
87:('BLD-000798','Generic opaque civilian dispatch shell only, no drone equipment, flight, targeting or operation.'),
88:('INF-000082','Abstract standalone pad visual reference only; no drone control, equipment or landing design.'),
90:('BLD-000770;BLD-000760','Generic opaque orbital terminal/cargo building candidates only; no launch, propulsion or integration systems.'),
93:('INF-000082','Generic abstract pad appearance candidate only; no booster, landing infrastructure or launch technology.'),
96:('BLD-000541;BLD-000751','Existing crop storage and footpath loading depot exterior, farm collection site composition pending.'),
98:('BLD-000641;FOD-000082;INF-000104','Cold storage shell, existing freight-container and new dock facade references; site placement pending.'),
99:('BLD-000051;INF-000094','Existing woven pen and new raised ramp exterior candidates; livestock loading layout not implemented.'),
100:('BLD-000131;BLD-000753','Existing log sorting yard and cart depot exterior reference; actual forest/landing arrangement pending.'),
103:('BLD-000184;BLD-000191;BLD-000756','Existing iron mine, sorting shelter and rail loading depot exterior; no mine machinery or resource operations.'),
106:('BLD-000797;BLD-000787','Existing road dispatch and storage shells, parcel sorting operation is abstract and interior.'),
107:('BLD-000734;BLD-000735','Generic opaque storage building candidates only, no fuel hardware or operation.'),
108:('BLD-000691;WTR-000037','Existing distribution-hub building and tanker trailer exterior; no actual filling/connection design.')}
terrain={
65:('WTR-000067;BLD-000072','Existing aqueduct/canal visual references; navigable canal requires terrain-conforming water and graph, not standalone asset.'),
74:('','Balloon mooring field requires terrain-only placement and generic civilian host; no aircraft/attachment technology.'),
75:('','Grass airstrip is terrain material and abstract route symbol, no aviation-standard or functional runway geometry.'),
102:('BLD-000038;BLD-000180','Existing dirt strip and aggregate quarry context; route conforms to terrain, no haul-road design.')}
hidden={
73:('','Specific submarine pen is not authored; restricted/military purpose outside civilian exterior art scope. Generic existing dock host may be considered later.'),
91:('','Specific launch or propulsion apparatus not authored; generic civilian facility shell only elsewhere. No launch equipment design.'),
92:('','Specific launch integration infrastructure not authored; no launch support structure, machinery or technical details.')}
with open('infrastructure_visual_audit_004.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_visual_brief','canonical_android','status','existing_visual_id','decision'])
 for i,m in enumerate(a[62:109],62):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()];visual=re.search(r'\*\*Original visual design:\*\* ([^\n]+)',body).group(1);android=re.search(r'\*\*Android assets:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct inert exterior visual module only. R0/R1 mesh alternatives, R2 transparent map symbol, no structural design or route logic.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  elif n in host:status='EXISTING_HOST_OR_COMPOSITE';ref,why=host[n]
  elif n in terrain:status='HOST_TERRAIN_PENDING';ref,why=terrain[n]
  else:assert n in hidden;status='HOST_HIDDEN_PENDING';ref,why=hidden[n]
  if n in {69,73,85,87,90,91,92,93,107}:visual='Generic opaque civilian exterior host only; no operational or technical appearance reproduced.'
  if n==97:why='Distinct tall grouped sealed cylinder-cluster and head-house silhouette; unlike BLD541 single cylinder or BLD543 crop store. No grain process or equipment design.'
  w.writerow([m.group(1),m.group(2),visual,android,status,ref,why])
print('Exact 128 INF profiles verified. Profiles 063–109 classified.')
