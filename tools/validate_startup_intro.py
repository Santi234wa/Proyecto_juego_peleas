import subprocess,os,pathlib
p=pathlib.Path.cwd();env=os.environ.copy();env['APPDATA']=str(pathlib.Path(env['TEMP'])/'ecos-startup-intro-validation')
r=subprocess.run(['C:/Users/Santiago/Desktop/Godot_v4.7.2-stable_win64.exe','--path','.', '--rendering-method','gl_compatibility','--max-fps','60','--script','res://tests/test_startup_intro.gd'],env=env,capture_output=True,timeout=50)
(p/'tools/intro_validation.log').write_bytes(r.stdout+r.stderr)
print('EXIT',r.returncode);print('ERRORS', (r.stdout+r.stderr).count(b'ERROR:'))
print((r.stdout+r.stderr).decode('utf8',errors='replace').encode('ascii',errors='replace').decode()[-3500:])

raise SystemExit(1 if r.returncode or b"ERROR:" in r.stdout+r.stderr else 0)
