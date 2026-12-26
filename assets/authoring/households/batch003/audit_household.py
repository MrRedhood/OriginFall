import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('../household001').glob('*.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='57ee5bd9d945d228ff1853274dc705df39e38fdd';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='a8a346e4f28a0c6c0264ab8cc59579dd44474606d47217b403825393961f23e3';s=raw.decode();a=list(re.finditer(r'^###\s+(HUT-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==142
new={89,95,101,106,108,119,120,130,141,142}
alias={
96:('HUT-000086','Reuse representative surface inspection cover wherever appropriate; stormwater/sewage network separation remains logical, chamber below-grade abstract.'),
97:('HUT-000083','Existing closed aboveground holding tank shape representative storage vessel; reclaimed water must NOT share content/network with wastewater. Distinct logical use.'),
99:('FOD-000015','Existing woven portable carry basket as representative empty household basket; waste collection, cleaning and contents separately modeled later.'),
100:('FOD-000010','Existing closed clay vessel shape as representative sealed ash bin; ash still separate inventory and safety state.'),
110:('FOD-000010','Existing closed portable vessel as representative food-scrap collection container; not food creation or waste process.')
}
compound={
102:('HUT-000101','Street waste collection point can compose existing covered bin instances, collection schedules and site remain unimplemented.'),
107:('HUT-000106 + HUT-000101','Neighborhood recycling station can use segmented sorting bench and covered bins as compatible exterior components; no implemented placement.'),
111:('HUT-000106 + HUT-000101','Glass sorting uses existing empty sorting bench and bins, separate glass inventory/handling; no duplicate new primary.'),
121:('BLD-000331/BLD-000333','Actual baking-house manifests explicitly include exterior masonry chimney; compatible building-integrated visual reference, standalone chimney component if needed remains separate design work.'),
131:('HUT-000076','Existing exterior heat-pump compressor appearance plausible component reuse for compatible split system; removing tank/actual mounting or HVAC function not implemented.')
}
pending={
87:('WTR-000116','Exact pending sewage lift station profile; do not duplicate building/service host.'),
90:('BLD-002771–BLD-002775','Exact pending Constructed Wetland Treatment families; no new duplicated wetland facility.'),
91:('WTR-000117','Pending wastewater treatment works family; no completed actual unit host.'),
92:('BLD-002781–BLD-002785','Exact pending Activated Sludge Plant families; no technical process design or verified asset.'),
93:('BLD-002791–BLD-002795','Exact pending Sludge Drying Facility families; no graphic contents, no duplicate outdoor facility.'),
94:('BLD-002806–BLD-002810','Pending Organic Compost Site family candidate; biosolids processing distinct and host not established.'),
98:('WTR-000122','Pending advanced closed-loop water recycling plant candidate; no verified membrane facility or technical treatment.'),
103:('VEH-000006','Exact pending cargo handcart visual candidate for refuse use; no duplicate vehicle asset.'),
104:('VEH-000020/VEH-000021','Pending ox cart/horse wagon visual candidates; no duplicate animal-drawn vehicle.'),
105:('VEH-000160','Exact pending waste collection truck; no duplicate vehicle asset.'),
109:('BLD-006481–BLD-006485','Exact pending Village Compost Yard family; no added duplicated building.'),
112:('BLD-002322','Exact pending metal scrap recovery processing shed; no actual metal waste design.'),
113:('BLD-002337/BLD-002826–BLD-002830','Pending paper waste recycling plant/mill family candidates; workshop host not verified.'),
114:('BLD-002831–BLD-002835','Exact pending Plastic Sorting Plant family.'),
115:('BLD-002841–BLD-002845','Exact pending Battery Recycling Works family; hazardous handling not modeled by art.'),
116:('BLD-002340','Pending electronic scrap recycling plant candidate; collection center host unresolved.'),
117:('','No exact verified hazardous household waste depot exterior host established.'),
118:('','No exact verified automated materials recovery plant exterior host established.')
}
abstract={88:'Grease interceptor normally hidden plumbing fixture/service, no independent exterior primary.'}
for n in range(122,130):abstract[n]='Typically integral window/room/indoor heating, ventilation, or cooling function; no explorable indoor appliance or independent exterior primary. Preserve source requirements and review exterior host-specific add-ons separately.'
for n in range(132,141):abstract[n]='Internal equipment, central/household service, or UI/controller functionality under exterior-only view; exterior-specific host additions require separate evidence. No duplicate kitchen/HVAC appliance.'
abstract[122]='Passive window shutter is host-integrated fabric/opening feature; exact exterior geometry depends on existing building family, no standalone cloned object.'
abstract[132]='Central ventilation unit typically internal plant/utility equipment; if specific future rooftop exterior air-handler is needed, review host and modular vent art, no claim this profile has verified exterior.'
abstract[136]='Ice cellar storage cabinet inside icehouse/room; existing BLD029 Ice House exterior is host only, not an explorable cabinet.'
abstract[138]='Induction hob internal culinary appliance, already abstract in FOD117; preserve HUT operation.'
abstract[139]='Electric cooking oven internal culinary appliance, already FOD118 abstract; preserve HUT operation.'
abstract[140]='Smart home utility controller logic/UI only, no duplicate display cabinet.'
with open('household_visual_audit_003.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_function','canonical_visual_spec','status','existing_visual_id','decision'])
 for i,m in enumerate(a[86:],86):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start() if i+1<len(a) else len(s)]
  fn=re.search(r'\*\*Function and operation:\*\* ([^\n]+)',body).group(1);spec=re.search(r'\*\*Visual/3D design:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct exterior-visible object; no new resource, actual treatment, electrical engineering, waste contents, indoor room or gameplay.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  elif n in compound:status='EXISTING_HOST_OR_COMPOSITE';ref,why=compound[n]
  elif n in pending:status='HOST_VISUAL_PENDING';ref,why=pending[n]
  else:assert n in abstract,(n,m.group(2));status='ABSTRACT_INTERNAL_UI_ONLY';ref='';why=abstract[n]
  if n==119:why+='Hood only over reused BLD031 hearth: no duplicated hearth visual or technical combustion design.'
  if n==130:why+='Distinct shallow external window-unit sleeve; separate from HUT076 heat-pump tank and not an added whole building.'
  if n==141:why+='Closed home cabinet; future compatible ENG battery asset family may reuse after review.'
  if n==142:why+='Closed domestic generator enclosure; future ENG154 natural gas standby generator exterior reuse candidate only, actual power/fuel/mechanism not implied.'
  w.writerow([m.group(1),m.group(2),fn,spec,status,ref,why])
print('56 final HUT087–142 reviewed:',len(new),len(alias),len(compound),len(abstract),len(pending))
