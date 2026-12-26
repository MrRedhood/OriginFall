import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*master_plan_001.md.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='56664d855adb650df9cd1e658ef17f646d3ff3b5';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='75684979a0fd43de6860f1862550446d2c4bf10ef179adbd427fe1220256df20';s=raw.decode();a=list(re.finditer(r'^###\s+(ENG-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==107
p2=next(pathlib.Path('.').glob('*ENG_000108_000183.md.gz'));b2=p2.read_bytes();assert hashlib.sha1(f'blob {len(b2)}\0'.encode()+b2).hexdigest()=='7c212593cce87efa5eb9e28cd7e85309e75f8234';raw2=gzip.decompress(b2);assert hashlib.sha256(raw2).hexdigest()=='df80dc399f02557d2359ba073223156910c2457ee360b3cd18866b6944be449d'
s=raw2.decode();a=list(re.finditer(r'^###\s+(ENG-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==76
new={108,113,121,122,136,148,149,152}
alias={
109:('HUT-000075','Existing solar thermal water heater exterior; not a duplicate heat-water fixture.'),
115:('ENG-000093','Existing sloping solar carport shade module; parking layout separate.'),
118:('WTR-000063','Existing floating panel raft exterior.'),
125:('ENG-000037','Existing orbital collector exterior, same speculative deployable panel family.'),
131:('HUT-000141','Existing closed wall battery cabinet visual; no battery technology.'),
136:('',''), # overwritten by NEW priority, distinct handled cassette
145:('ENG-000136','Generic sealed battery-exterior concept only; vehicle installation hidden and pending.'),
153:('HUT-000142','Existing generic sealed generator enclosure; no fuel details.'),
154:('HUT-000142','Same opaque weatherproof enclosure visual, no gas system.'),
158:('ENG-000031','Existing underwater-style shrouded rotor exterior.'),
159:('ENG-000024','Existing complete tapered wind-turbine rotor exterior.'),
161:('ENG-000091','Existing towable closed utility trailer silhouette; no fuel/generator functionality.'),
169:('ENG-000078','Existing weatherproof wall box exterior, no controller or real electrical details.'),
171:('ENG-000047','Existing sealed distribution cabinet silhouette; internals not modelled.'),
172:('ENG-000076','Existing public EV pedestal fixture.'),
175:('ENG-000079','Existing overhead depot service arch form, no equipment functionality.'),
176:('ENG-000081','Existing closed exchange kiosk visual; robotic manipulation not modelled.'),
179:('ENG-000070','Existing generic forecourt canopy and closed decorative service plinths.'),
182:('ENG-000070','Existing neutral forecourt canopy; no hydrogen equipment.'),
}
del alias[136]
host={
112:('WTR-000008','Existing rigid panel component shape; future blue-speckled material/roof attachment, not a separate visual mesh yet.'),
140:('HUT-000076;WTR-000025','Generic closed insulated vessel exterior references only; tank-scale adaptation pending, no salt or thermal technology.'),
111:('WTR-000008;LGT-000052','Existing rigid panel family, future roof attachment pending.'),
114:('WTR-000008','Existing rigid panel and rack family; ground mount/placement not implemented.'),
116:('WTR-000008;WTR-000091','Existing solar borewell and irrigation fixture exterior references, no actual pump.'),
117:('WTR-000008','Rigid panel exterior reference only; greenhouse host and translucent roof pending.'),
119:('WTR-000063;ENG-000093','Existing rigid panel rows and canopy supports; no tracking mechanism.'),
120:('ENG-000028;WTR-000063','Existing tower receiver silhouette and panel field references; no thermal or optical engineering.'),
123:('WTR-000008','Existing protective-panel exterior family; research materials hidden.'),
124:('WTR-000063','Existing panel row art; terrain and robotic cleaning behavior pending.'),
127:('HUT-000141','Existing sealed cabinet repeated as opaque storage host; individual batteries/technology hidden.'),
132:('HUT-000141','Existing sealed cabinet repeated as storage bank; module placement not implemented.'),
133:('FOD-000082;HUT-000141','Existing freight-container shell and battery cabinet visual candidates; container conversion pending, no new shell count.'),
134:('HUT-000141;BLD-000738','Existing closed storage cabinet and utility shell array; layout pending.'),
141:('WTR-000049;WTR-000050;BLD-000736','Existing exterior dam segments and generic storage building, terrain and reservoir integration pending.'),
143:('BLD-000738','Generic closed energy storage facility exterior only; no battery chemical/process machinery.'),
144:('HUT-000141;BLD-000738','Existing closed cabinet/energy storage host array; no chemistry-specific components.'),
146:('HUT-000141;BLD-000738','Generic energy storage building and opaque cabinet references; internal racks/test bench not modelled.'),
147:('BLD-000760;HUT-000141','Generic orbital freight shell and closed cabinet visuals; no radiation engineering.'),
150:('WTR-000070;HUT-000142','Existing waterwheel and closed housing exterior as future host composition, no mechanics.'),
151:('BLD-000312;ENG-000024','Windmill and modern turbine exterior visual references; no electrical equipment.'),
155:('WTR-000118;HUT-000142','Generic closed domed vessel and generator enclosure exterior, no fuel or chemical process.'),
156:('BLD-000721','Generic closed conversion facility exterior only, no gasifier/engine machinery.'),
157:('BLD-000716;WTR-000067','Generic hydro facility and exterior channel assets, no hydraulic operation.'),
160:('BLD-000713','Generic generation hall exterior only; internal rotating machinery not modelled.'),
162:('WTR-000063;HUT-000142;ENG-000047','Panel field and opaque equipment cabinets as future composition, no power system.'),
163:('BLD-000715;ENG-000008','Generic generation hall and exterior radiator silhouettes only; no gas/heat process.'),
164:('HUT-000142','Closed utility cabinet exterior candidate; hospital shell and attachment pending.'),
165:('HUT-000142;BLD-000735','Generic closed utility cabinet and storage shell only, no hydrogen or fuel equipment.'),
166:('BLD-000720','Generic opaque nuclear-generation facility host reference only; no reactor/turbine/cooling engineering.'),
167:('BLD-000720','Generic opaque facility host only; speculative specific fusion silhouette not authored.'),
170:('BLD-000741;ENG-000047','Existing distribution building and closed cabinet forms; layout pending.'),
173:('ENG-000076;ENG-000093','Existing pedestal and canopy modules, future charge plaza placement pending.'),
174:('BLD-000757;ENG-000079','Existing road depot shell and overhead service fixture, future farm host placement pending.'),
177:('ENG-000093;ENG-000076;HUT-000141','Existing panel shade, pedestal and battery cabinet exterior candidates, no electrical operations.'),
178:('BLD-000734;ENG-000070','Generic closed energy storage building and canopy exterior only, no fuel equipment.'),
180:('ENG-000070;BLD-000757','Generic canopy and road freight host only; no fuel equipment.'),
181:('BLD-000755;ENG-000047','Marine loading host and opaque service cabinet, no electrical crane or actual shore power.'),
183:('BLD-000760;BLD-000734','Generic closed cargo and opaque storage buildings as candidate host, no propellant devices or handling.'),
}
hidden={
110:('','Bench demonstration is interior/education; tiny cells do not require a new exterior model.'),
126:('','Bench research cell internal/abstract; no new exterior.'),
128:('','Battery room internals not visible; no new exterior.'),
129:('','Cell assembly is interior; no new exterior or chemistry.'),
130:('','Small portable pack is inventory-scale; exterior visual unnecessary at world camera.'),
135:('','Underfloor vehicle pack hidden, no chassis or components.'),
137:('','Forklift internal tray hidden, vehicle host pending.'),
138:('','Enclosed marine battery room hidden; vehicle host pending.'),
139:('','Compact aircraft internal pack hidden; vehicle host pending.'),
142:('','Internal rotor hall machinery is hidden; no flywheel details or exterior requirement.'),
168:('','Indoor inverter hidden; outdoor control box already exists.'),
}
# The portable cassette is a distinct carryable case, not internal vehicle packs.
alias.pop(145);hidden[145]=('','Sealed composite underfloor vehicle item hidden in future vehicle host; no duplicate portable cassette.')
# Generic opaque housing candidate only: do not preserve technical equipment descriptions in art crosswalk.
sensitive={140,143,147,153,154,155,156,160,161,162,163,165,166,167,170,178,180,182,183}
with open('energy_visual_audit_003.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_category_era','canonical_visual_brief','status','existing_visual_id','decision'])
 for i,m in enumerate(a):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start() if i+1<len(a) else len(s)];family=re.search(r'\*\*Family / earliest era:\*\* ([^\n]+)',body).group(1)
  visual='Opaque generic exterior host only; no technical details reproduced.' if n in sensitive else re.search(r'\*\*Original 3D design:\*\* ([^\n]+)',body).group(1).split(' No commercial branding')[0]
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct inert art exterior only; no actual equipment design or operations.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  elif n in host:status='EXISTING_HOST_OR_COMPOSITE';ref,why=host[n]
  else:assert n in hidden;status='HOST_HIDDEN_PENDING';ref,why=hidden[n]
  w.writerow([m.group(1),m.group(2),family,visual,status,ref,why])
print('Exact source 76 expansion profiles verified.')
