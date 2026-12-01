import os, subprocess, pathlib, json, re, time, sys
sys.stdout.reconfigure(errors="backslashreplace")
root=pathlib.Path.cwd()
env=os.environ.copy(); env['APPDATA']=str(pathlib.Path(env['TEMP'])/'ecos-integration-validation-20261201')
engine='C:/Users/Santiago/Desktop/Godot_v4.7.2-stable_win64.exe'
results=json.loads((root/"tools/integration_results.json").read_text(encoding="utf8")) if (root/"tools/integration_results.json").exists() else []
for test in sorted(root.glob('tests/test_*.gd')):
    if any(r['test']==test.name for r in results): continue
    source=test.read_text(encoding='utf-8-sig'); scene=test.with_suffix('.tscn')
    args=['--headless','--max-fps','120','--path',str(root)]
    if 'extends SceneTree' in source: args+=['--script','res://tests/'+test.name]
    elif scene.exists(): args+=['res://tests/'+scene.name]
    else: continue
    start=time.time()
    try:
        run=subprocess.run([engine]+args,env=env,capture_output=True,timeout=24)
        content=(run.stdout+run.stderr).decode('utf-8',errors='replace'); code=run.returncode
    except subprocess.TimeoutExpired as e:
        content=((e.stdout or b'')+(e.stderr or b'')).decode('utf-8',errors='replace'); code=None
    errors=list(dict.fromkeys(line.strip() for line in content.splitlines() if re.search(r'SCRIPT ERROR|ERROR:|Assertion failed|Parse Error',line)))
    status='TIMEOUT' if code is None else ('FAIL' if code or errors else 'PASS')
    (root/'tools'/('integration_'+test.stem+'.log')).write_text(content,encoding='utf8')
    results.append(dict(test=test.name,status=status,exit=code,seconds=round(time.time()-start,1),errors=errors[:8]))
    (root/'tools/integration_results.json').write_text(json.dumps(results,ensure_ascii=False,indent=2),encoding='utf8')
    print(test.name,status,('; '.join(errors[:2]))[:250],flush=True)
