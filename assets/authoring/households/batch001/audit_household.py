import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='57ee5bd9d945d228ff1853274dc705df39e38fdd';text=gzip.decompress(b);assert hashlib.sha256(text).hexdigest()=='a8a346e4f28a0c6c0264ab8cc59579dd44474606d47217b403825393961f23e3';s=text.decode()
a=list(re.finditer(r'^###\s+(HUT-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==142
new={6,17,18,19,20,23,24,29,30,33}
alias={1:('BLD-000034','Actual BLD034 verified geometry signature screened reed exterior privacy shelter; representative early open-air latrine exterior.'),3:('BLD-000034','Existing Village Latrine screened exterior; shared village sanitation capacity, hygiene and access remain distinct logical requirements.')}
compound={2:('BLD-000034 + BLD-000008','Existing screened latrine and timber shelter as candidate roofed privacy composition; actual placement and below-ground pit unimplemented.')}
pending={21:('BLD-003661–BLD-003665','Exact pending public bathhouse family; heating and water supply remain logical, no verified exterior host yet.')}
abstract={
4:'Composting dry toilet internal fixture; pending dedicated external BLD006441–006445 Composting Latrine Station family is separate if later exterior facility required.',
5:'Urine-diverting toilet is an internal fixture; no visible waste or explorable room.',
7:'Public bathhouse toilet inside bathhouse; host BLD003661–003665 pending.',
8:'Gravity flush toilet normally indoor.',
9:'Dual-flush toilet indoor fixture, no duplicate shell.',
10:'Vacuum toilet indoor fixture/vehicle or habitat equipment.',
11:'Accessible washroom toilet internal room/fixture; actual accessibility rules remain unimplemented.',
12:'Marine onboard toilet internal to vessel; no duplicate vehicle.',
13:'Train carriage toilet internal to carriage.',
14:'Aircraft lavatory internal to aircraft.',
15:'Smart water-saving toilet internal fixture.',
16:'Closed-loop habitat toilet internal to habitat, no exterior spacecraft duplication.',
22:'Copper soaking tub normally household/bathhouse interior; existing outdoor basin visuals are distinct and do not complete this logical operation.',
25:'Modern shower enclosure internal fixture.',
26:'Low-flow shower internal fixture; separate operation/efficiency profile, not new exterior.',
27:'Accessible roll-in shower internal fixture; no actual accessibility implementation.',
28:'Public changing room internal to bathhouse/facility, no explorable room.',
31:'Electric washing machine usually indoor laundry appliance.',
32:'Front-load efficient washer indoor; separate efficiency requirements, not duplicate exterior.'}
with open('household_visual_audit_001.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_function','canonical_visual_spec','status','existing_visual_id','decision'])
 for i,m in enumerate(a[:33]):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()]
  fn=re.search(r'\*\*Function and operation:\*\* ([^\n]+)',body).group(1);spec=re.search(r'\*\*Visual/3D design:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct exterior-visible portable fixture or outdoor installation. No new resource, health/sanitation design, connection, indoor room or gameplay.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  elif n in compound:status='EXISTING_HOST_OR_COMPOSITE';ref,why=compound[n]
  elif n in pending:status='HOST_VISUAL_PENDING';ref,why=pending[n]
  else:assert n in abstract;status='ABSTRACT_INTERNAL_UI_ONLY';ref='';why=abstract[n]
  if n==17:why+='Broad low stepped bathing platform differs from verified BLD065 actual 12m timber mooring dock geometry.'
  if n==30:why+='Compact vertically stacked clothes rollers over tub differs from FOD027 horizontal crop crushing rollers on work stand.'
  w.writerow([m.group(1),m.group(2),fn,spec,status,ref,why])
print('Exact HUT source 142 headings; first 33: 10 new, 2 shared, 1 composite, 19 internal/UI-only, 1 pending host.')
