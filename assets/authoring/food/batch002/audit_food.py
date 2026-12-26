import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('../food001').glob('*.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='ecf3746cf034f88f61e5402c9ee9f90e225d1b9b';s=gzip.decompress(b).decode()
a=list(re.finditer(r'^###\s+(FOD-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==150
new={18,25,27,29,33,34,37,46,48,53}
alias={
19:('FOD-000007','Portable hand grain mill and rotary hand quern share the same representative stone-mill appliance.'),
20:('BLD-000311','Existing actual signature stone wheat loft with waterwheel and separate race.'),
21:('BLD-000312','Existing actual signature barley round tapered windmill and detached store.'),
30:('BLD-000116','Existing herbal drying house as representative spice/herb drying exterior, not identical recipe.'),
35:('BLD-000042','Existing seed sorting hut representative early cleaning/sorting workshop visual; any later factory interior remains abstract.'),
38:('BLD-000084','Existing slaughterhouse exterior; hygiene requirements are not visual claims.'),
42:('BLD-000109','Existing exact fish cleaning station.'),
43:('BLD-000064','Existing outdoor fish drying platform/yard.'),
44:('BLD-000110','Existing exact fish smoking house.'),
47:('BLD-000060','Existing primitive milking shed exterior.'),
50:('BLD-000104','Existing cheesemaking hut representative dairy host at matching era; industrial operations are not implied.'),
52:('BLD-000103','Existing butter-churning hut exterior representative house host.')
}
compound={
23:('BLD-000314','Existing oat industrial curved mill hall and classifier store as generic industrial host; electric roller mechanisms internally abstract. Do not equate equipment or claim power connection.'),
24:('BLD-000315','Existing rice elevated timber mill and covered receiving deck representative host; hulling equipment abstract, not the same grinding recipe.'),
31:('BLD-000075 + FOD-000006/FOD-000007','Existing grain grinding hut and hand slab/quern object where exterior-visible. Spice recipe and actual placement unimplemented.'),
36:('BLD-000115/FOD-000025','Existing oilseed pressing hut plus portable hand press if exterior-visible. Cold press process remains separate.'),
40:('BLD-000085 or BLD-000028','Existing smoke-curing hut for smoking or salted-food store exterior when appropriate; no universal process equivalence.'),
41:('BLD-000082','Existing butcher workshop as host; sausage equipment/room internal abstract.'),
49:('BLD-000106','Existing dairy processing house representative exterior. Pasteurization equipment internal abstract; no safety/heat connection inferred.')
}
abstract={
26:'Hydraulic oilseed press typically installed inside processing host; no explorable indoor machinery required. Keep UI/service/technology record.',
32:'Pulse cleaning line principally internal processing equipment; use era-suitable host building visuals without inventing extra exterior line.',
39:'Meat cutting room is an indoor room, not standalone exterior.',
45:'Fish filleting line is internal processing equipment; use existing fish processing exterior host when applicable.',
51:'Yogurt fermentation room is internal, not standalone exterior.',
54:'Egg packing room is interior; packing operation and inventory remain abstract.'
}
pending={
22:('BLD-005901–BLD-005905','Exact Steam Flour Mill family in pending building registry; do not count or imply verified visual.'),
28:('','No exact verified sugar boiling house host established. Preserve requirement and reconcile against future building catalog; not a duplicate generic hut.')
}
with open('food_profile_visual_audit_002.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_function','canonical_asset_spec','status','existing_visual_id','decision'])
 for i,m in enumerate(a[17:54],17):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()]
  fn=re.search(r'\*\*Function:\*\* ([^\n]+)',body).group(1);spec=re.search(r'\*\*Original Android 3D asset:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct exterior-visible portable/outdoor installation; no new building or resource ID.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  elif n in compound:status='EXISTING_HOST_OR_COMPOSITE';ref,why=compound[n]
  elif n in abstract:status='ABSTRACT_INTERNAL_UI_ONLY';ref='';why=abstract[n]
  elif n in pending:status='HOST_VISUAL_PENDING';ref,why=pending[n]
  else:raise AssertionError(n)
  w.writerow([m.group(1),m.group(2),fn,spec,status,ref,why])
print('Source verified; reviewed 37 profiles: 10 new, 12 shared, 7 host/composite, 6 abstract/internal, 2 pending host.')
