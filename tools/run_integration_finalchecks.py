import os,pathlib,subprocess,json
root=pathlib.Path.cwd();env=os.environ.copy();env['APPDATA']=str(pathlib.Path(env['TEMP'])/'ecos-integration-finalchecks-20261201');results=[]
for name in ['test_ko_cinematic','test_perfect_guard']:
 try:
  r=subprocess.run(['C:/Users/Santiago/Desktop/Godot_v4.7.2-stable_win64.exe','--path','.','--rendering-method','gl_compatibility','--max-fps','60','--script','res://tests/integration_test_bootstrap.gd','--','res://tests/'+name+'.gd'],env=env,capture_output=True,timeout=70)
  text=(r.stdout+r.stderr).decode('utf8',errors='replace');code=r.returncode
 except subprocess.TimeoutExpired as e:
  text=((e.stdout or b'')+(e.stderr or b'')).decode('utf8',errors='replace');code=None
 errors=list(dict.fromkeys(l.strip() for l in text.splitlines() if 'ERROR:' in l or 'SCRIPT ERROR' in l or l.startswith('FAIL')))
 status='TIMEOUT' if code is None else 'FAIL' if code or errors else 'PASS'
 (root/('tools/finalcheck_'+name+'.log')).write_text(text,encoding='utf8')
 results.append(dict(test=name+'.gd',status=status,exit=code,errors=errors[:6]))
 (root/'tools/integration_finalcheck_results.json').write_text(json.dumps(results,ensure_ascii=False,indent=2),encoding='utf8')
 print(name,status,flush=True)
