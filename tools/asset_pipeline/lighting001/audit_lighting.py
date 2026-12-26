import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='42ea3f80d8a7cb271089b1d5f820331747e98e61';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='dbd0ed45dafc059ec2261eb64994e6103a2561848f17665361b0d461c307b0ea';s=raw.decode();a=list(re.finditer(r'^###\s+(LGT-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==120
new={2,4,6,7,8,9,11,12,13,14}
alias={1:('BLD-000031','Existing verified open stone-ring hearth and fuel/coal exterior, no duplicate primary. Actual powered ember/night overlay still needs integration; do not claim current BLD art emissive.'),3:('LGT-000002','Same representative branch torch silhouette; resin-bound fuel and brighter amber tip retained as separate power/material parameter, no new mesh count.'),5:('BLD-000031','Existing verified stone-ring hearth visual, same physical ring silhouette. Campfire fuel/lighting state and active light budget separate.')}
compound={10:('LGT-000002','Existing torch exterior can be mounted as fixed vertical stake if compatible; no duplicate torch or placement claim. Distinct resinous pitchwood fuel and mounting profile retained.')}
with open('lighting_visual_audit_001.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_installation','canonical_appearance','canonical_android_lod','status','existing_visual_id','decision'])
 for i,m in enumerate(a[:14]):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()]
  install=re.search(r'\*\*Installation and purpose:\*\* ([^\n]+)',body).group(1);appearance=re.search(r'\*\*Original exterior appearance:\*\* ([^\n]+)',body).group(1);lod=re.search(r'\*\*Android LOD:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct exterior lamp/torch/beacon shape; visual emissive and off art only, no dynamic light, consumable/resource or gameplay implementation.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  else:assert n in compound;status='EXISTING_HOST_OR_COMPOSITE';ref,why=compound[n]
  w.writerow([m.group(1),m.group(2),install,appearance,lod,status,ref,why])
print('Exact source 120 headings, first 14 reviewed: 10 new, 3 shared, 1 mounting composition.')
