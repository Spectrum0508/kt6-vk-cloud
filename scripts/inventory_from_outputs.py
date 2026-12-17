"""Read ONLY kt6 terraform output -json. Does not connect to hosts or set trust."""
import argparse,json,ipaddress
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('outputs');p.add_argument('--admin-cidr',required=True);p.add_argument('--out',required=True);a=p.parse_args()
data=json.loads(Path(a.outputs).read_text(encoding='utf-8-sig'))
def v(k):return data[k]['value']
def ip(s):return str(ipaddress.IPv4Address(s))
net=ipaddress.ip_network(a.admin_cidr,strict=False)
if net.prefixlen==0:raise ValueError('Public administrator CIDR forbidden')
lb=ip(v('lb_ip'));public=ip(v('lb_floating_ip'));apps={k:ip(x) for k,x in v('apps').items()};db=ip(v('db_host'))
if len(apps)!=2 or len(set([lb,*apps.values(),db]))!=4:raise ValueError('Expected distinct LB, two apps and DB')
if not all(ipaddress.ip_address(x).is_private for x in [lb,*apps.values(),db]):raise ValueError('Private service addresses required')
out=Path(a.out)
if out.exists():raise FileExistsError('Refuse to overwrite existing inventory')
hosts={f'app{k}':{'ansible_host':x,'private_ip':x} for k,x in apps.items()}
inventory={'all':{'vars':{'ansible_user':'ubuntu','lab_project':'devops-korolev','admin_cidr':str(net),'db_host':db},'children':{'lb':{'hosts':{'lb1':{'ansible_host':public,'private_ip':lb}}},'apps':{'vars':{'ansible_ssh_common_args':'-o ProxyJump=ubuntu@'+public},'hosts':hosts}}}}
out.write_text(json.dumps(inventory,indent=2)+'\n',encoding='utf8');print('Inventory created; verify SSH host fingerprints and set key path before playbook.')
