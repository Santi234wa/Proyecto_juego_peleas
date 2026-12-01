import pathlib,re,subprocess,json
root=pathlib.Path.cwd();missing={}
for folder in ['scenes','resources','scripts']:
 for path in (root/folder).rglob('*'):
  if path.suffix not in ['.gd','.tscn','.tres']:continue
  for ref in re.findall(r'res://[^"\s\)\]\}]+',path.read_text(encoding='utf8',errors='replace')):
   if '%' in ref or not pathlib.Path(ref).suffix:continue
   if not (root/ref[6:]).exists():missing.setdefault(ref,[]).append(str(path.relative_to(root)))
print(json.dumps(missing,ensure_ascii=False,indent=2))
