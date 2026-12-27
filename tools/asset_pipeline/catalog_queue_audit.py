"""Private, read-only catalog routing audit. Never export source text to public CI."""
import csv,gzip,re,json,argparse
from pathlib import Path
def main():
 p=argparse.ArgumentParser();p.add_argument('--root',type=Path,default=Path('.'));p.add_argument('--limit',type=int,default=20);a=p.parse_args()
 root=a.root
 with gzip.open(root/'docs/assets/asset_checklist.csv.gz','rt',encoding='utf-8-sig') as f:
  rows=list(csv.DictReader(f))
 if not rows:raise ValueError('Empty asset checklist')
 status=next((k for k in rows[0] if k.lower().strip()=='status'),None)
 if status is None:raise ValueError('Unknown checklist schema')
 pending=[r for r in rows if r[status].strip()=='PENDING_REVIEW']
 print(json.dumps({'checklist_rows':len(rows),'pending_review':len(pending),'sample':pending[:a.limit]},ensure_ascii=False,indent=2))
if __name__=='__main__':main()
