import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('../food001').glob('*.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='ecf3746cf034f88f61e5402c9ee9f90e225d1b9b';s=gzip.decompress(b).decode()
a=list(re.finditer(r'^###\s+(FOD-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==150
new={82,90,94,99,109,110,111,112,113,114}
alias={55:('BLD-000078','Exact existing Community Bread Oven exterior.'),73:('BLD-000027','Existing Community Granary.'),74:('BLD-000024','Existing Raised Timber Granary.'),75:('BLD-000026','Existing Root Cellar.'),76:('BLD-000029','Existing Ice House.'),77:('BLD-000030','Existing Early Trade Warehouse as representative dry-food storage exterior, era dependent.'),78:('BLD-000028','Existing Salted-Food Store representative dry storage exterior. Salt handling and inventory remain different.'),85:('BLD-000541/BLD-000545','Actual crop-storage manifest: wheat masonry store with separate conical cylinder and millet three domed clay storage silos. Matching-era visual reuse only; food safety remains logical.')}
compound={
56:('BLD-000331/BLD-000078','Existing wheat baking house or communal oven exterior, depending era; flatbread production remains distinct and internal.'),
59:('BLD-000331','Existing wheat baking house as compatible exterior host; pastry recipe/equipment internal.'),
61:('BLD-000086','Existing exterior food drying rack geometry where pasta drying is exterior-visible; host/placement unresolved.'),
72:('BLD-000008 + BLD-000031 + FOD-000010/FOD-000013','Shared cooking canopy/hearth/portable utensils where exterior-visible, not a verified composed game object.'),
83:('BLD-000550','Existing vegetable crop storage exterior as representative perishables warehouse; controlled atmosphere fruit store technology and suitability NOT implied.'),
89:('BLD-000030','Existing dry warehouse exterior for appropriate era; dedicated ration dispatch logistics remain abstract.'),
92:('BLD-000008 + BLD-000031','Same representative communal cooking shelter/hearth composition as FOD011, no implemented placement.'),
104:('BLD-000331','Existing baking house as bakery exterior host; café frontage/UI/placement needs later design. No separate cloned building.'),
106:('FOD-000094 + FOD-000099','Exterior catering camp can compose stall and food-service trailer modules (art from same batch), placement not implemented.'),
107:('FOD-000099 + BLD-000008','General noncombat exterior food-service trailer and optional shelter can serve disaster relief, placement not implemented.')}
abstract={
57:'Grain porridge kitchen is internal cooking operation; use existing cookware outside only where appropriate.',
58:'Soup/stew kitchen internal operation, cookware reused; no explorable room.',
60:'Noodle workshop process typically inside suitable host; no new indoor appliance/room required by exterior scope.',
62:'Confectionery kitchen internal operation.',
63:'Jam/preserve kitchen internal operation; cooking vessels shared.',
64:'Pickling workshop typically indoor operation; vessel visual reuse where outside.',
65:'Soup canning line internal factory equipment.',
66:'Vegetable canning line internal factory equipment.',
79:'Refrigerated pantry is a kitchen/warehouse interior fixture, not standalone building.',
80:'Walk-in cold room internal enclosure, no explorable interior.',
86:'Vacuum packaging station is internal processing machinery.',
91:'Household hearth kitchen is internal household function; use already available external hearth when visible.',
93:'Tavern kitchen interior.',
96:'Farm worker canteen kitchen/process internal to existing appropriate host.',
97:'School meal kitchen internal institutional service.',
98:'Hospital nutrition kitchen internal institutional service.',
100:'Ship galley inside vessel; no duplicate transport vehicle or indoor fixture model.',
101:'Rail dining carriage kitchen inside train; no duplicate vehicle.',
102:'Aircraft galley inside aircraft; no duplicate aircraft or interior.',
103:'Restaurant kitchen interior.',
105:'Food delivery kitchen indoor process; courier logistics abstract.',
108:'Automated meal assembly kitchen indoor equipment/operations.'}
pending={
67:('','No exact verified ready-meal factory exterior host identified; reconcile later building catalog.'),
68:('','No exact verified frozen meal factory exterior host identified.'),
69:('','No exact verified breakfast cereal plant exterior host identified.'),
70:('','No exact verified prepared plant-protein workshop host identified.'),
71:('','No exact verified snack roasting factory exterior host identified.'),
81:('BLD-005866–BLD-005870','Exact pending Cold Storage Warehouse family; freezer technology requirements remain separate; no verified coverage.'),
84:('BLD-005856–BLD-005860 / BLD-004731–BLD-004735','Pending fermentation cellar families; no verified exterior yet.'),
87:('','No verified dedicated dehydration plant exterior host established; internal equipment abstract.'),
88:('','No verified freeze-drying facility exterior host established; internal process abstract.'),
95:('','No exact verified public market food hall host; do not use an unrelated shelter as a full hall.')}
with open('food_profile_visual_audit_003.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_function','canonical_asset_spec','status','existing_visual_id','decision'])
 for i,m in enumerate(a[54:114],54):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()]
  fn=re.search(r'\*\*Function:\*\* ([^\n]+)',body).group(1);spec=re.search(r'\*\*Original Android 3D asset:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct exterior-visible cargo, portable, market or field-service object; no new building or resource ID.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  elif n in compound:status='EXISTING_HOST_OR_COMPOSITE';ref,why=compound[n]
  elif n in abstract:status='ABSTRACT_INTERNAL_UI_ONLY';ref='';why=abstract[n]
  elif n in pending:status='HOST_VISUAL_PENDING';ref,why=pending[n]
  else:raise AssertionError(n)
  w.writerow([m.group(1),m.group(2),fn,spec,status,ref,why])
print('Source 150 exact; reviewed 60 FOD055–114.',len(new),len(alias),len(compound),len(abstract),len(pending))
