# Build, run both test suites and copy a self-reloading dev bundle to the executor workspace.
# Usage: bash tests/tools/dev.sh
cd "$(dirname "$0")/../.."
powershell -ExecutionPolicy Bypass -File ./build.ps1 | grep "main.lua\|rror"
(python tests/test_defense_matrix.py 2>&1 | grep -v PASS\] | tail -5) & (python tests/test_edge_cases_100.py 2>&1 | grep -v PASS\] | tail -3) & wait
python - <<'P'
import os,re
s=open('main.lua',encoding='utf-8').read()
s,n=re.subn(r"ClientCtx\.reloadCode = '[^\n]*'", lambda m: "ClientCtx.reloadCode = 'loadstring(readfile(\"cal_dev.lua\"))()'", s); assert n==1
open(os.path.expandvars('%LOCALAPPDATA%/Madium/Workspace/cal_dev.lua'),'w',encoding='utf-8',newline='\n').write(s)
P
