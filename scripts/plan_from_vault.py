"""Pass decrypted Vault password to Terraform through child environment, never command arguments.
Requires installed ansible-vault, PyYAML and terraform on the deployment controller.
Only PLAN is supported. The plan file is sensitive and must stay private.
"""
import argparse,subprocess,os,yaml
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('terraform_dir');p.add_argument('vault_file');p.add_argument('--vault-password-file',required=True);p.add_argument('--plan-file',required=True);a=p.parse_args()
directory=Path(a.terraform_dir).resolve();plan=Path(a.plan_file).resolve()
if plan.exists():raise FileExistsError('Refuse to overwrite a saved plan')
r=subprocess.run(['ansible-vault','view',str(Path(a.vault_file).resolve()),'--vault-password-file',str(Path(a.vault_password_file).resolve())],capture_output=True,check=True)
password=yaml.safe_load(r.stdout)['vault_db_password']
if len(password)<20:raise ValueError('Database password must be at least20 characters')
env=os.environ.copy();env['TF_VAR_db_password']=password
try:
 code=subprocess.run(['terraform','-chdir='+str(directory),'plan','-input=false','-out='+str(plan)],env=env).returncode
finally:env.pop('TF_VAR_db_password',None);password=None
raise SystemExit(code)
