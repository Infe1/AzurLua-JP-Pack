$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$modVsWhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$modVsRoot = & $modVsWhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $modVsRoot) { throw 'Local Visual C++ x64 compiler is required.' }
$env:APMI_VCVARS = Join-Path $modVsRoot 'VC\Auxiliary\Build\vcvars64.bat'
New-Item -ItemType Directory -Path build -Force | Out-Null
# Generate system forwarders for every named and ordinal-only XInput export.
# This also handles a Windows installation outside C:\Windows.
$modSystemLibrary = Join-Path $env:WINDIR 'System32\XInput1_4.dll'
@'
import os,pathlib,struct
b=pathlib.Path(os.environ['WINDIR'],'System32','XInput1_4.dll').read_bytes()
pe=struct.unpack_from('<I',b,0x3c)[0]; n=struct.unpack_from('<H',b,pe+6)[0]
opt=pe+24; sec=opt+struct.unpack_from('<H',b,pe+20)[0]
ss=[struct.unpack_from('<IIII',b,sec+i*40+8) for i in range(n)]
def off(r):
 for vs,va,rs,rp in ss:
  if va<=r<va+max(vs,rs): return rp+r-va
 return r
v=struct.unpack_from('<IIHHIIIIIII',b,off(struct.unpack_from('<I',b,opt+112)[0]))
names=off(v[9]); ords=off(v[10]); named={}
for i in range(v[7]):
 p=off(struct.unpack_from('<I',b,names+i*4)[0])
 named[struct.unpack_from('<H',b,ords+i*2)[0]]=b[p:b.index(b'\0',p)].decode()
f=off(v[8]); target=str(pathlib.Path(os.environ['WINDIR'],'System32','XInput1_4'))
lines=['// Generated from the installed Windows XInput1_4 export table.']
for i in range(v[6]):
 if not struct.unpack_from('<I',b,f+i*4)[0]: continue
 ordinal=v[5]+i; name=named.get(i)
 if name: export=f'/export:{name}={target}.{name},@{ordinal}'
 else: export=f'/export:APMI_Ordinal{ordinal}={target}.#{ordinal},@{ordinal},NONAME'
 export=export.replace('\\','\\\\')
 lines.append(f'#pragma comment(linker, "{export}")')
pathlib.Path('build/xinput_forwarders.h').write_text('\n'.join(lines)+'\n',encoding='ascii')
'@ | python -
if ($LASTEXITCODE -ne 0) { throw 'Export generation failed.' }
& .\native-build.cmd
if ($LASTEXITCODE -ne 0) { throw 'Native build failed.' }
