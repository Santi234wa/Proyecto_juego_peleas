import concurrent.futures,ctypes,csv,datetime,hashlib,json,os,pathlib,subprocess,tempfile,time,sys
from ctypes import wintypes
PROJECT=pathlib.Path(__file__).resolve().parents[1]
OUT=PROJECT/'docs/qa_rubrica'
OUT.mkdir(parents=True,exist_ok=True)
EXE=pathlib.Path(os.environ.get('ECOS_GODOT',str(pathlib.Path.home()/'Desktop/Godot/Godot_v4.7.2-stable_win64_console.exe')))
if not EXE.exists(): raise SystemExit('Define ECOS_GODOT con la ruta del ejecutable de Godot.')
RUN=pathlib.Path(tempfile.mkdtemp(prefix='ecos-rubrica-'))
DB=pathlib.Path(os.environ['APPDATA'])/'Godot/app_userdata/peleas/ecos.sqlite'
before=hashlib.sha256(DB.read_bytes()).hexdigest() if DB.exists() else None
NAMES=['qa_full_playtest','fighter_contact','combo_flow','adaptive_matches','training_mode','pause_menu','local_profiles','sqlite_profiles','sqlite_admin','profiles_ui','admin_visual','perfect_guard','whiff_punish','story_presentation','ending_route']

def command(name,graphical=False):
    args=[str(EXE)]
    args+=['--rendering-method','gl_compatibility','--resolution','1152x648'] if graphical else ['--headless']
    args+=['--max-fps','60']
    script=PROJECT/f'tests/test_{name}.gd'
    if 'extends SceneTree' in script.read_text(encoding='utf-8-sig'):
        args+=['--script','res://tests/integration_test_bootstrap.gd','--',f'res://tests/test_{name}.gd']
    else:args+=[f'res://tests/test_{name}.tscn','--']
    if name in ['local_profiles','sqlite_profiles']:args+=['--ecos-admin']
    if name in ['sqlite_admin','admin_visual']:args+=['--ecos-manager']
    return args

def execute(name):
    folder=RUN/name;folder.mkdir()
    args=command(name,name in ['profiles_ui','admin_visual','sqlite_admin'] or 'frame_post_draw' in (PROJECT/f'tests/test_{name}.gd').read_text(encoding='utf-8-sig'))
    start=time.monotonic()
    logfile=OUT/(name+'.log')
    with logfile.open('w',encoding='utf8') as log:
        process=subprocess.Popen(args,cwd=PROJECT,env={**os.environ,'APPDATA':str(folder)},stdout=log,stderr=subprocess.STDOUT)
        try:
            code=process.wait(timeout=65)
        except subprocess.TimeoutExpired:
            subprocess.run(['taskkill','/PID',str(process.pid),'/T','/F'],capture_output=True)
            process.wait(timeout=10)
            code='TIMEOUT'
    stdout=logfile.read_text(encoding='utf8',errors='replace')
    failures=[line for line in stdout.splitlines() if line.startswith('FAIL ') or '[FAIL]' in line or 'SCRIPT ERROR' in line]
    passed=code==0 and not failures
    print(name,'PASS' if passed else 'REVIEW',flush=True)
    return {'test':name,'passed':passed,'exit_code':code,'seconds':round(time.monotonic()-start,3),'failures':failures}

if '--performance-only' in sys.argv:
    previous_report=json.loads((OUT/'results.json').read_text(encoding='utf8'))
    results=previous_report['tests']
else:
    with concurrent.futures.ThreadPoolExecutor(3) as pool: results=list(pool.map(execute,NAMES))
# Performance runs alone to avoid contention from the test processes.
perfdir=RUN/'performance';perfdir.mkdir()
args=command('qa_performance',True)
# The console launcher can spawn a child process. Measure the rendering executable itself.
render_exe=EXE.with_name(EXE.name.replace('_console.exe','.exe'))
if render_exe.exists(): args[0]=str(render_exe)
perf_log=(OUT/'performance.log').open('w',encoding='utf8')
process=subprocess.Popen(args,cwd=PROJECT,env={**os.environ,'APPDATA':str(perfdir)},stdout=perf_log,stderr=subprocess.STDOUT)
kernel=ctypes.WinDLL('kernel32',use_last_error=True)
kernel.OpenProcess.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
kernel.OpenProcess.restype=wintypes.HANDLE
kernel.GetProcessTimes.argtypes=[wintypes.HANDLE]+[ctypes.POINTER(wintypes.FILETIME)]*4
class MemoryCounters(ctypes.Structure):
    _fields_=[('cb',wintypes.DWORD),('PageFaultCount',wintypes.DWORD)]+[(n,ctypes.c_size_t) for n in ['PeakWorkingSetSize','WorkingSetSize','QuotaPeakPagedPoolUsage','QuotaPagedPoolUsage','QuotaPeakNonPagedPoolUsage','QuotaNonPagedPoolUsage','PagefileUsage','PeakPagefileUsage']]
kernel.K32GetProcessMemoryInfo.argtypes=[wintypes.HANDLE,ctypes.POINTER(MemoryCounters),wintypes.DWORD]
kernel.CloseHandle.argtypes=[wintypes.HANDLE]
handle=kernel.OpenProcess(0x410,False,process.pid)
os_samples=[];previous=None;previous_wall=None
while process.poll() is None:
    wall=time.monotonic()
    values=[wintypes.FILETIME() for _ in range(4)]
    memory=MemoryCounters();memory.cb=ctypes.sizeof(memory)
    if handle and kernel.GetProcessTimes(handle,*[ctypes.byref(v) for v in values]):
        total=sum(((v.dwHighDateTime<<32)+v.dwLowDateTime) for v in values[2:])/10000000
        cpu=(total-previous)/(wall-previous_wall)*100/os.cpu_count() if previous is not None else None
        kernel.K32GetProcessMemoryInfo(handle,ctypes.byref(memory),memory.cb)
        os_samples.append({'cpu_machine_percent':cpu,'working_set_mib':memory.WorkingSetSize/1048576})
        previous=total;previous_wall=wall
    if len(os_samples)>240:
        process.terminate();break
    time.sleep(0.25)
if handle:kernel.CloseHandle(handle)
process.wait(timeout=10)
perf_log.close()
log=(OUT/'performance.log').read_text(encoding='utf8',errors='replace')
(OUT/'performance.log').write_text(log,encoding='utf8')
rawpath=perfdir/'Godot/app_userdata/peleas/performance.json'
performance=json.loads(rawpath.read_text(encoding='utf8')) if rawpath.exists() else {'samples':[]}
(OUT/'performance_raw.json').write_text(json.dumps(performance,indent=2),encoding='utf8')
summary=[]
for scenario in ['menu','torneo','valle_del_fin','dimension_ecos']:
    rows=[s for s in performance['samples'] if s['scenario']==scenario]
    if not rows:continue
    values=sorted(s['frame_ms'] for s in rows)
    summary.append({'scenario':scenario,'frames':len(rows),'fps':round(1000*len(rows)/sum(values),2),'p95_frame_ms':round(values[int((len(values)-1)*.95)],2),'max_frame_ms':round(max(values),2),'mean_process_ms':round(sum(r['process_ms'] for r in rows)/len(rows),3),'peak_static_mib':round(max(r['static_mib'] for r in rows),2)})
with (OUT/'performance.csv').open('w',encoding='utf8',newline='') as file:
    writer=csv.DictWriter(file,fieldnames=list(summary[0]) if summary else ['scenario'])
    writer.writeheader();writer.writerows(summary)
after=hashlib.sha256(DB.read_bytes()).hexdigest() if DB.exists() else None
unchanged=before==after and (previous_report.get('real_database_unchanged',False) if '--performance-only' in sys.argv else True)
report={'started_local':datetime.datetime.now().astimezone().isoformat(),'godot':str(EXE),'temporary_data':str(RUN),'tests':results,'real_database_unchanged':unchanged,'performance':summary,'os_samples':os_samples,'performance_exit_code':process.returncode,'logical_processors':os.cpu_count(),'rendering_executable':args[0]}
(OUT/'results.json').write_text(json.dumps(report,indent=2),encoding='utf8')
print(json.dumps({'passed':sum(t['passed'] for t in results),'total':len(results),'database_unchanged':before==after,'performance':summary},indent=2),flush=True)

if not all(t['passed'] for t in results) or not unchanged or process.returncode!=0 or len(summary)!=4:
    raise SystemExit(1)
