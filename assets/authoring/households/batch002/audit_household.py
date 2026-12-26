import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('../household001').glob('*.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='57ee5bd9d945d228ff1853274dc705df39e38fdd';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='a8a346e4f28a0c6c0264ab8cc59579dd44474606d47217b403825393961f23e3';s=raw.decode();a=list(re.finditer(r'^###\s+(HUT-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==142
new={37,39,55,56,58,60,75,76,83,86}
alias={
38:('FOD-000010','Representative closed clay storage vessel already modeled as fermentation jar; drinking-water use/cleanliness is separate.'),
52:('HUT-000019','Existing portable wooden wash tub as representative dishwashing basin; use HUT018 carved basin if explicitly stone. No duplicate fixture.'),
80:('BLD-000071','Actual BLD071 signature linear gravity-fed clay-lined ditch segment. Physical drainage ditch exterior can reuse this geometry; wastewater, irrigation and potable networks MUST remain distinct and are not implemented.')
}
compound={
36:('HUT-000018/HUT-000019 + HUT-000055','Existing wash basin/tub and heatable water vessel can be visible component art where appropriate. No sterilization or health claim from props; actual validated treatment and service remain logical.'),
40:('HUT-000037 + HUT-000018','Existing jar and basin as possible outdoor pitcher-wash composition; actual supply and placement not implemented.'),
61:('HUT-000060 + BLD-000033','Manual outdoor pump fixture and existing masonry well exterior where compatible; actual household well source, connection and pumping remain separate.')
}
abstract={}
for n in (34,35,41,42,43,44,45,46,47,48,49,50,51,53,54,57,59,62,73,74,76,77,78):
 if n in new:continue
 abstract[n]='Normally internal household/service appliance, fitting, hidden equipment or UI-only function; no independent exterior or explorable room. Preserve source requirements.'
for n in range(63,73):abstract[n]='Hidden utility pipe/manifold/fitting/sensor or network overlay; not a separate exterior primary; service connection, compatibility and conservation remain unimplemented.'
abstract[35]='Personal hygiene dispenser normally a wall-mounted internal fixture or minor component at existing public wash station; no new standalone exterior primary.'
abstract[77]='District hot-water exchanger typically internal plant/service equipment, compatible external host review needed if required.'
abstract[78]='Smart water meter is hidden/service UI and monitoring component, not a separate exterior primary.'
abstract[79]='Underground soak pit, no below-grade or explorable interior art; avoid portraying soak pit as potable water source.'
abstract[81]='Lined septic tank normally below grade; WTR114 related pending profile, actual treatment/permit/location not designed or implemented.'
abstract[82]='Septic leach field normally below grade and indicated through logical area/overlay; WTR114 related planning, no new giant surface fixture.'
abstract[84]='Underground small-bore sewer junction, route/UI overlay only; no explorable underground interior.'
abstract[85]='Underground street sewer main, logical pipe/service overlay, not independent exterior mesh.'
with open('household_visual_audit_002.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_function','canonical_visual_spec','status','existing_visual_id','decision'])
 for i,m in enumerate(a[33:86],33):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()]
  fn=re.search(r'\*\*Function and operation:\*\* ([^\n]+)',body).group(1);spec=re.search(r'\*\*Visual/3D design:\*\* ([^\n]+)',body).group(1)
  if n in new:
   status='NEW_VISUAL_PENDING';ref='';why='Distinct exterior-visible portable/service object, no new resource, water, health, sanitation or technical connection claim.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  elif n in compound:status='EXISTING_HOST_OR_COMPOSITE';ref,why=compound[n]
  else:assert n in abstract,(n,m.group(2));status='ABSTRACT_INTERNAL_UI_ONLY';ref='';why=abstract[n]
  if n==39:why+='Exact pending WTR011 Rain barrel is future reuse candidate; no duplicate primary now.'
  if n==60:why+='Actual BLD074 is pivoted timber counterweight lift, not this compact hand pump. WTR004 hand-pump groundwater well pending future compatible composition.'
  if n==75:why+='Roof heater collector/closed tank visually distinct from FOD147 communal solar kitchen; no thermal engineering.'
  if n==76:why+='Representative exterior compressor/tank; future HUT131 split-system compatible exterior compressor reuse candidate only.'
  if n==83:why+='Closed aboveground holding tank representative exterior object; no visible contents or treatment/pressure design.'
  if n==86:why+='Surface access cover/collar only; no underground shaft or service status.'
  w.writerow([m.group(1),m.group(2),fn,spec,status,ref,why])
print('53 source HUT034–086 reviewed:',len(new),len(alias),len(compound),len(abstract))
