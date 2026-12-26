import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='42ea3f80d8a7cb271089b1d5f820331747e98e61';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='dbd0ed45dafc059ec2261eb64994e6103a2561848f17665361b0d461c307b0ea';s=raw.decode();a=list(re.finditer(r'^###\s+(LGT-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==120
new={47,48,49,50,51,52,54,55,57,58}
alias={53:('LGT-000051','Existing flat LED head and pole; smart sensor cap can be a minor material/attachment change, no duplicate primary.')}
compound={56:('','Tunnel ceiling lighting is concealed within host infrastructure; no interior tunnel asset under exterior-only requirement. Host exterior entrance lighting may be composed after verified host.')}
with open('lighting_visual_audit_004.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_installation','canonical_appearance','canonical_android_lod','status','existing_visual_id','decision'])
 for i,m in enumerate(a[46:58],46):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()]
  install=re.search(r'\*\*Installation and purpose:\*\* ([^\n]+)',body).group(1);appearance=re.search(r'\*\*Original exterior appearance:\*\* ([^\n]+)',body).group(1);lod=re.search(r'\*\*Android LOD:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct exterior lamp/torch/beacon shape; visual emissive and off art only, no dynamic light, consumable/resource or gameplay implementation.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  else:assert n in compound;status='HOST_PENDING_EXTERIOR_SCOPE';ref,why=compound[n]
  w.writerow([m.group(1),m.group(2),install,appearance,lod,status,ref,why])
print('Exact source 120 headings, 47–58 reviewed: 10 new, 1 shared visual, 1 concealed host pending.')
