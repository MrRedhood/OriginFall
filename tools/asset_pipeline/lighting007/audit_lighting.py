import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='42ea3f80d8a7cb271089b1d5f820331747e98e61';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='dbd0ed45dafc059ec2261eb64994e6103a2561848f17665361b0d461c307b0ea';s=raw.decode();a=list(re.finditer(r'^###\s+(LGT-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==120
new={118,120}
alias={114:('PLT-000286','Existing verified Glowfern mature living glow visual; garden marker placement composition and plant ecology not implemented, no fictional species invented.')}
compound={115:('LGT-000108','Stylized directional indicator graphic from existing projector art on future landing-zone host; no real laser, aiming, navigation or control.'),116:('LGT-000057','Existing linear strip on exterior pathway, placement/color parameter pending.'),117:('LGT-000046','Paired red markers compose existing rail signal light visual, no alternating behavior or rail function.'),119:('LGT-000062;LGT-000102','Existing capped ground marker and solar surface visual; sandy environment, amber hue and host composition remain pending.')}
with open('lighting_visual_audit_007.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_installation','canonical_appearance','canonical_android_lod','status','existing_visual_id','decision'])
 for i,m in enumerate(a[113:],113):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start() if i+1<len(a) else len(s)]
  install=re.search(r'\*\*Installation and purpose:\*\* ([^\n]+)',body).group(1);appearance=re.search(r'\*\*Original exterior appearance:\*\* ([^\n]+)',body).group(1);lod=re.search(r'\*\*Android LOD:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct exterior lamp/torch/beacon shape; visual emissive and off art only, no dynamic light, consumable/resource or gameplay implementation.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  else:assert n in compound;ref,why=compound[n];status='EXISTING_HOST_OR_COMPOSITE' if ref else 'HOST_SHADER_PENDING'
  w.writerow([m.group(1),m.group(2),install,appearance,lod,status,ref,why])
print('Exact source 120 headings, 114–120 reviewed: 2 new, 1 shared visual, 4 host compositions.')
