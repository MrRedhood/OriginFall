import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*master_plan_001.md.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='56664d855adb650df9cd1e658ef17f646d3ff3b5';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='75684979a0fd43de6860f1862550446d2c4bf10ef179adbd427fe1220256df20';s=raw.decode();a=list(re.finditer(r'^###\s+(ENG-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==107
p2=next(pathlib.Path('.').glob('*ENG_000108_000183.md.gz'));b2=p2.read_bytes();assert hashlib.sha1(f'blob {len(b2)}\0'.encode()+b2).hexdigest()=='7c212593cce87efa5eb9e28cd7e85309e75f8234';raw2=gzip.decompress(b2);assert hashlib.sha256(raw2).hexdigest()=='df80dc399f02557d2359ba073223156910c2457ee360b3cd18866b6944be449d'
new={70,76,78,79,81,91,93,101}
alias={
49:('ENG-000047','Closed controller cabinet shell, no controller implementation.'),
52:('BLD-000701','Existing wood fuel yard exterior; drying operation not implemented.'),
53:('BLD-000702','Existing charcoal preparation yard exterior; depot operation not implemented.'),
54:('BLD-000703','Existing coal preparation yard exterior; sorting is not implemented.'),
56:('BLD-000724','Existing generic oil conversion plant exterior shell only.'),
57:('BLD-000725','Existing generic natural gas conversion building exterior only.'),
60:('WTR-000118','Closed domed vessel exterior family; no chemical or biological function.'),
69:('WTR-000024','Existing elevated closed water tower exterior.'),
72:('ENG-000070','Same brand-free forecourt canopy and closed service plinths, no fuel details.'),
82:('ENG-000070','Same neutral closed forecourt shelter, no hydrogen equipment.'),
83:('ENG-000070','Same neutral closed forecourt shelter, no gas equipment.'),
92:('HUT-000083','Existing sealed storage container forms; no fuel contents or cache operation.'),
}
host={
77:('ENG-000076;ENG-000093','Public charger and solar shelter module composition, place in future host; speed has no independent geometry requirement.'),
97:('BLD-000059;BLD-000058','Existing animal watering trough and neighboring animal-management host candidate, feed service not implemented.'),
50:('BLD-000797;ENG-000047','Existing dispatch building and sealed cabinet shells; grid operation not implemented.'),
51:('ENG-000076;ENG-000047','Public pedestal and cabinet composition; vehicle host placement pending.'),
55:('BLD-000704','Existing generic oil preparation yard exterior, no extraction machinery.'),
58:('BLD-000721','Existing generic conversion shell, no fuel-specific machinery or process.'),
59:('BLD-000721','Existing generic conversion shell, no fuel-specific machinery or process.'),
61:('BLD-000725','Generic closed industrial conversion host only; no hydrogen-production machinery.'),
62:('BLD-000735','Generic closed storage host only; no pressure or fuel equipment.'),
63:('BLD-000724','Generic conversion-building host only; no fuel synthesis.'),
64:('BLD-000758;BLD-000734','Generic air freight and storage shells only; no terminal engineering.'),
65:('BLD-000755;BLD-000734','Generic marine loading and storage shells only; no fuel handling.'),
66:('BLD-000760;BLD-000724','Generic closed orbital cargo and industrial host candidate only; no propellant machinery or processes.'),
67:('BLD-000760;BLD-000734','Generic opaque orbital cargo/storage shell only; no propellant functionality.'),
68:('BLD-000756;BLD-000733','Existing rail loading depot and opaque storage reference; coaling service not simulated.'),
71:('ENG-000070;BLD-000757','Neutral forecourt with truck loading host; no fuel hardware.'),
73:('ENG-000070;BLD-000734','Existing generic closed canopy/tank building host for rural placement; no operational fuel.'),
74:('ENG-000070;BLD-000757','Same canopy and truck/road loading host, fleet service not implemented.'),
75:('BLD-000734','Generic closed energy storage building reference only; contents not modelled.'),
80:('ENG-000079;BLD-000757','Same overhead charger silhouette and road depot, no megacharge technology.'),
84:('BLD-000755;WTR-000118','Generic shoreline loading/closed service references; marine host layout pending.'),
85:('BLD-000755;ENG-000076','Marine host with inert exterior pedestal, placement pending.'),
86:('BLD-000758;ENG-000070','Air freight host and generic neutral roof shelter, no fuel equipment.'),
87:('BLD-000758;ENG-000079','Air freight host with overhead exterior cabinet, no actual aircraft charging.'),
88:('BLD-000760','Generic closed orbital cargo host only; no launch equipment or operation.'),
89:('BLD-000760','Generic closed orbital cargo shell; no propellant equipment.'),
90:('ENG-000070;ENG-000076;ENG-000093','Existing inert shelter, pedestal and panel canopy, host layout not implemented.'),
94:('BLD-000777;ENG-000079','Road maintenance host and overhead exterior fixture.'),
95:('BLD-000780;ENG-000081','Orbital maintenance shell and closed exterior kiosk forms, actual offworld host pending.'),
96:('BLD-000770;ENG-000047','Generic orbital transfer terminal and closed service cabinet exterior.'),
98:('BLD-000771','Existing maintenance building shell; cycle parking/repair host pending.'),
99:('BLD-000753;ENG-000076;BLD-000059','Existing generic depot, charger and trough references; rural layout pending.'),
100:('ENG-000091','Repeated portable trailer visuals; convoy composition and vehicles not implemented.'),
102:('BLD-000756;ENG-000079','Rail depot and overhead fixture; track placement pending.'),
103:('BLD-000758','Generic air freight shell only, no hydrogen equipment.'),
104:('BLD-000734;ENG-000070','Generic storage/canopy hosts only, no fuel equipment.'),
105:('ENG-000081;BLD-000755','Closed exchange kiosk with marine loading depot host; pier placement pending.'),
106:('ENG-000076;BLD-000719','Public pedestal and geothermal generation building references; no electricity operation.'),
107:('ENG-000037;BLD-000770','Speculative panel object and orbital transfer shell; docking integration pending.'),
}
hidden={}
with open('energy_visual_audit_002.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_category_era','canonical_visual_brief','status','existing_visual_id','decision'])
 for i,m in enumerate(a[48:107],48):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start() if i+1<len(a) else len(s)];family=re.search(r'\*\*Category and earliest era:\*\* ([^\n]+)',body).group(1);visual=re.search(r'\*\*Functional design:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct inert exterior art only, no real fuel/electrical/engineering, transmission, safety or gameplay design.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  elif n in host:status='EXISTING_HOST_OR_COMPOSITE';ref,why=host[n]
  else:assert n in hidden;status='HOST_HIDDEN_PENDING';ref,why=hidden[n]
  w.writerow([m.group(1),m.group(2),family,visual,status,ref,why])
print('Exact ENG source 107 + continuation 76 verified by full gzip hash. Next 59 reviewed.')
