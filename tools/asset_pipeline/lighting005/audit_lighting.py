import pathlib,gzip,re,hashlib,csv
p=next(pathlib.Path('.').glob('*.gz'));b=p.read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()=='42ea3f80d8a7cb271089b1d5f820331747e98e61';raw=gzip.decompress(b);assert hashlib.sha256(raw).hexdigest()=='dbd0ed45dafc059ec2261eb64994e6103a2561848f17665361b0d461c307b0ea';s=raw.decode();a=list(re.finditer(r'^###\s+(LGT-\d+)\s+—\s+([^\n]+)',s,re.M));assert len(a)==120
new={62,65,66,67,68,69,70,72,73,79}
alias={63:('LGT-000062','Same raised ground fixture visual with distinct white emitter alternative, no new primary.'),64:('LGT-000062','Low perimeter points use existing ground marker family; placement and appropriate color parameter not yet integrated.')}
compound={59:('LGT-000057','Existing linear exterior strip on bus shelter host; attachment and color parameter separate.'),60:('LGT-000057','Existing linear white strip on platform canopy host; no duplicate fixture.'),61:('LGT-000036;LGT-000050','Existing reflector or array heads on cargo crane host; attachment pending.'),71:('LGT-000057','Existing linear strip on balcony rail; placement pending.'),74:('LGT-000057','Existing white strip scaled/placed at loading bay, host integration pending.'),75:('LGT-000057','Existing neutral white canopy strip, hospital host attachment pending.'),76:('LGT-000051','Existing compact white exterior pole lamp at school gate, host placement.'),77:('','Facade sign shader/emissive surface; no independent host sign geometry verified for this profile.'),78:('','Shopfront window tint and emissive panel belongs to existing building exterior material, host mapping and test pending.')}
with open('lighting_visual_audit_005.csv','w',newline='') as f:
 w=csv.writer(f);w.writerow(['profile_id','name','canonical_installation','canonical_appearance','canonical_android_lod','status','existing_visual_id','decision'])
 for i,m in enumerate(a[58:79],58):
  n=int(m.group(1)[4:]);body=s[m.end():a[i+1].start()]
  install=re.search(r'\*\*Installation and purpose:\*\* ([^\n]+)',body).group(1);appearance=re.search(r'\*\*Original exterior appearance:\*\* ([^\n]+)',body).group(1);lod=re.search(r'\*\*Android LOD:\*\* ([^\n]+)',body).group(1)
  if n in new:status='NEW_VISUAL_PENDING';ref='';why='Distinct exterior lamp/torch/beacon shape; visual emissive and off art only, no dynamic light, consumable/resource or gameplay implementation.'
  elif n in alias:status='SHARED_VISUAL';ref,why=alias[n]
  else:assert n in compound;ref,why=compound[n];status='EXISTING_HOST_OR_COMPOSITE' if ref else 'HOST_SHADER_PENDING'
  w.writerow([m.group(1),m.group(2),install,appearance,lod,status,ref,why])
print('Exact source 120 headings, 59–79 reviewed: 10 new, 2 shared visuals, 7 existing host compositions, 2 shader/host pending.')
