import os,subprocess,pathlib,json
root=pathlib.Path.cwd();env=os.environ.copy();env['APPDATA']=str(pathlib.Path(env['TEMP'])/'ecos-integration-rendered-20261201')
names=['test_hud_integration','test_manga_hud','test_main_menu_backgrounds','test_torneo_ambient','test_valle_ambient','test_dimension_animated']
results=[]
for name in names:
    scene=root/('tests/'+name+'.tscn')
    target=['res://tests/'+scene.name] if scene.exists() else ['--script','res://tests/'+name+'.gd']
    try:
        r=subprocess.run(['C:/Users/Santiago/Desktop/Godot_v4.7.2-stable_win64.exe','--path','.','--rendering-method','gl_compatibility','--max-fps','60']+target,env=env,capture_output=True,timeout=45)
        text=(r.stdout+r.stderr).decode('utf8',errors='replace');code=r.returncode
    except subprocess.TimeoutExpired as e:
        text=((e.stdout or b'')+(e.stderr or b'')).decode('utf8',errors='replace');code=None
    errors=list(dict.fromkeys(l.strip() for l in text.splitlines() if 'ERROR:' in l or 'SCRIPT ERROR' in l))
    status='TIMEOUT' if code is None else 'FAIL' if code or errors else 'PASS'
    (root/('tools/rendered_'+name+'.log')).write_text(text,encoding='utf8')
    results.append(dict(test=name+'.gd',status=status,exit=code,errors=errors[:6]))
    (root/'tools/integration_rendered_results.json').write_text(json.dumps(results,ensure_ascii=False,indent=2),encoding='utf8')
    print(name,status,flush=True)
