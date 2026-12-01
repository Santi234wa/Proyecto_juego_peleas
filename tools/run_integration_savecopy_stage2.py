import pathlib,os,subprocess
root=pathlib.Path.cwd(); e=os.environ.copy();e['APPDATA']=str(pathlib.Path(e['TEMP'])/'ecos-integration-savecopy-20261201')
source=pathlib.Path(os.environ['APPDATA'])/'Godot/app_userdata/peleas/save_data.cfg';dest=pathlib.Path(e['APPDATA'])/'Godot/app_userdata/peleas/save_data.cfg';dest.parent.mkdir(parents=True,exist_ok=True)
if source.exists(): dest.write_bytes(source.read_bytes())
r=subprocess.run(['C:/Users/Santiago/Desktop/Godot_v4.7.2-stable_win64.exe','--headless','--max-fps','120','--path','.','res://tests/test_stage2a_ecos.tscn'],env=e,capture_output=True,timeout=30)
(root/'tools/integration_savecopy_stage2.log').write_bytes(r.stdout+r.stderr)
print('stage2 with isolated save copy exit',r.returncode)
