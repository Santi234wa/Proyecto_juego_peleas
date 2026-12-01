import os,pathlib,subprocess,json
root=pathlib.Path.cwd();env=os.environ.copy();env['APPDATA']=str(pathlib.Path(env['TEMP'])/'ecos-integration-bootstrap-20261201');results=[]
for name in ['test_character_attack_animations','test_ko_cinematic','test_p2_all_fighters','test_player2_madara_controls']:
 try:
  r=subprocess.run(['C:/Users/Santiago/Desktop/Godot_v4.7.2-stable_win64.exe','--headless','--path','.','--max-fps','120','--script','res://tests/integration_test_bootstrap.gd','--','res://tests/'+name+'.gd'],env=env,capture_output=True,timeout=22)
  text=(r.stdout+r.stderr).decode('utf8',errors='replace');code=r.returncode
 except subprocess.TimeoutExpired as e:
  text=((e.stdout or b'')+(e.stderr or b'')).decode('utf8',errors='replace');code=None
 errors=list(dict.fromkeys(l.strip() for l in text.splitlines() if 'ERROR:' in l or 'SCRIPT ERROR' in l))
 status='TIMEOUT' if code is None else 'FAIL' if code or errors else 'PASS'
 (root/('tools/bootstrap_'+name+'.log')).write_text(text,encoding='utf8')
 results.append(dict(test=name+'.gd',status=status,exit=code,errors=errors[:6]))
 (root/'tools/integration_bootstrap_results.json').write_text(json.dumps(results,ensure_ascii=False,indent=2),encoding='utf8')
 print(name,status,flush=True)
