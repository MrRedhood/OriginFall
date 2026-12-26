import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='42ea3f80d8a7cb271089b1d5f820331747e98e61';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='dbd0ed45dafc059ec2261eb64994e6103a2561848f17665361b0d461c307b0ea';s=raw.decode();a=list(re.finditer(r'^###\s+(LGT-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==120
new={34,35,36,37,38,40,42,43,44,46}
alias={32:('LGT-000019','Existing roadside lantern post geometry; pier weathered material and context can vary without new primary.'),39:('LGT-000037','Existing globe post form; rail platform installation and service separate.'),45:('LGT-000037','Existing globe post silhouette; electrical rather than gas service is distinct simulation state, no extra mesh.')}
compound={29:('LGT-000027','Existing hanging street lantern on inn facade; signage/host attachment separate.'),30:('LGT-000027','Existing metal lantern hung under market awning; scale and host placement separately configured.'),31:('LGT-000006','Existing elevated fire/beacon on future watchtower host, no new tower or fire visual count.'),33:('LGT-000028','Paired portable lantern shape mounted on carriage exterior; vehicle host integration pending.'),41:('LGT-000036','Existing exterior reflector lamp mounted on mast with scaling, no new primary; host attachment separate.')}
with open('lighting_visual_audit_003.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_installation','canonical_appearance','canonical_android_lod','status','existing_visual_id','decision'])
 for i,m in enumerate(a[28:46],28):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()]
  install=re.search(r'\*\*Installation and purpose:\*\* ([^\n]+)',body).group(1);appearance=re.search(r'\*\*Original exterior appearance:\*\* ([^\n]+)',body).group(1);lod=re.search(r'\*\*Android LOD:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct exterior lamp/torch/beacon shape; visual emissive and off art only, no dynamic light, consumable/resource or gameplay implementation.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  else:assert n in compound;status='EXISTING_HOST_OR_COMPOSITE';ref,why=compound[n]
  w.writerow([m.group(1),m.group(2),install,appearance,lod,status,ref,why])
print('Exact source 120 headings, 29–46 reviewed: 10 new, 3 shared visuals, 5 host compositions.')
