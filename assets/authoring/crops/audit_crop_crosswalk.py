import argparse,csv,gzip,re,hashlib
from pathlib import Path
def blob(p):
 b=p.read_bytes();return hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()
def parse(path,prefix):
 txt=gzip.open(path,'rt').read();a=list(re.finditer(r'^###\s+('+prefix+r'-\d+)\s+—\s+([^\n]+)',txt,re.M))
 return {int(m.group(1)[4:]):(m.group(2).strip(),txt[m.end():a[i+1].start() if i+1<len(a) else len(txt)]) for i,m in enumerate(a)}
root=Path(__file__).resolve().parents[3]
args=argparse.ArgumentParser(description='Reproduce initial canonical crop visual crosswalk without altering current status.')
args.add_argument('--out',type=Path,required=True)
out=args.parse_args().out
Ppath=root/'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz'
Cpath=root/'docs/ecology/agriculture/originfall_crops_cultivation_seasons_harvest_master_plan_001_CRP_000001_000193.md.gz'
if out.resolve()==(root/'docs/assets/crop_visual_crosswalk.csv').resolve():raise SystemExit('Refuse overwrite of the authoritative crosswalk; choose dedicated audit output.')
assert blob(Ppath)=='0fdc1e4257db5b5e72108b595c32b13d5cc95318'
assert blob(Cpath)=='5ce6a5efd6f919767334951fd34a3380197a7be4'
P=parse(Ppath,'PLT');C=parse(Cpath,'CRP')
assert len(P)==293 and len(C)==193
pltaliases={34:28,145:26,146:26,148:28,152:55,153:27,160:66,164:35,167:35,172:45,184:48,191:17,204:21,205:22,207:23,210:25,213:65,219:66,220:212,231:56,255:185,261:183}
assert len(pltaliases)==22
aliases={
155:(83,'Red lentil seed/cotyledon color does not require separate standing lentil plant; preserve separate product.'),
170:(206,'Avocado crop and existing avocado tree visual are the same biological source.'),
171:(208,'Papaya crop and papaya plant visual are the same biological source.'),
172:(209,'Dragon fruit and dragon fruit cactus visual are the same biological source.'),
174:(16,'Cultivated fig and prior wild fig representative Ficus crown/fruit visual; source does not specify cultivar morphology.'),
177:(37,'Cashew nut/apple already represented in existing cashew host plant.'),
187:(248,'Generic clover forage shares existing red-clover visual by default; use white clover PLT-000249 for explicitly white-clover fields; no new species specified.'),
189:(251,'Pasture use of same ryegrass representative standing plant.'),
}
newtraits={149:'Spelt wheat elongated lax hulled ear, distinguish from bread wheat; provisional representative cultivar.',150:'Pearl millet cylindrical thick bristled heads; canonical row incorrectly describes a fruit tree; botanical cereal identity controls visuals only.',151:'Finger millet radial digitated seed spikes.',152:'Black gram trifoliate leaves and dark elongated pods.',153:'Lupin palmate leaves and tall flowering racemes.',154:'Adzuki bean trifoliate foliage with narrow pendulous mature pods.',156:'Winged bean climbing vine and unmistakably four-winged pods.',164:'Zucchini bush-type squash with elongated near-ground fruit; generic prior squash fruit differs.',169:'Cultivated strawberry robust leaf crown and larger red accessory fruit; separate visible orchard cultivar archetype from wild strawberry.',173:'Kiwi climbing woody vine with broad leaves and hanging fuzzy brown fruit.',175:'Pistachio rounded tree with distinct clustered reddish/split nuts.',176:'Almond tree with lanceolate leaves and fuzzy drupes.',178:'Sunflower tall tall stalk, radiating yellow ligules and brown seed head.',179:'Rapeseed branched yellow flowering racemes, blue-green lobed leaves and narrow siliques.',180:'Sesame erect leafy crop and upright narrow capsules.',181:'Safflower thorny-like narrow leaves and orange-red flower heads.',182:'Castor bean large palmate leaves and clustered spiny fruit; represent visual only.',183:'Oil palm massive dense red-orange fruit bunch at crown base; distinct from coconut/date palms.',184:'Mustard seed representative narrow-leaved mustard; source does not specify species; differentiate visible erect racemes and pale siliques from rapeseed.',185:'Niger seed branching slender plant with smaller yellow ray flowers.',188:'Napier grass tall lush basal clump and long bristly inflorescences.',191:'Vetiver dense upright narrow blade tussock and slender panicles.'}
assert len(newtraits)==22
rows=[]
for n,(name,s) in C.items():
 m=re.search(r'\*\*plant reference:\*\* ([^;]+)',s);assert m
 ref=m.group(1).strip(); refnum=re.search(r'PLT-(\d+)',ref)
 products=re.search(r'\*\*Products and uses:\*\* ([^\n]+)',s).group(1).split('. Yields')[0]
 prior=re.search(r'\*\*previous resource IDs:\*\* ([^\n]+)',s).group(1).strip()
 if refnum:
  p=int(refnum.group(1));assert name.casefold()==P[p][0].casefold(),(n,name,P[p][0])
  visual=pltaliases.get(p,p);state='SHARED_VISUAL';why='Explicit canonical plant reference; keep each crop/use/harvest ID separate.'
 elif n in aliases:
  p,why=aliases[n];visual=pltaliases.get(p,p);state='SHARED_VISUAL'
 else:
  assert n in newtraits,(n,name);p=None;visual=None;state='NEW_VISUAL_PENDING';why=newtraits[n]
 rows.append([f'CRP-{n:06}',name,ref,prior,products,state,f'PLT-{visual:06}' if visual else '',P[visual][0] if visual else '',why])
assert len([r for r in rows if r[5]=='SHARED_VISUAL'])==171
with out.open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['crop_id','crop_name','canonical_source_plant_reference','canonical_previous_resource_ids','canonical_products_and_uses','visual_status','visual_primary_id','visual_primary_name','visual_decision']);w.writerows(rows)
print('193 exact crop rows: 171 shared (163 exact + 8 semantic), 22 distinct art candidates')
