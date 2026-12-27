import sys, subprocess, os
HERE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, HERE)
import game
L, H = os.environ['BENCH_LIBS'], os.environ['BENCH_FURY']   # see all.sh
folders=[L+'/LibDebugLogger',L+'/LibAddonMenu-2.0',L+'/LibAsync',L+'/LibCustomMenu',L+'/LibGroupBroadcast',H+'/libfury/LibFury',H+'/furyscommandcenter/FurysCommandCenter',H+'/furystanktoolset/FurysTankTools',H+'/furyshealertoolset/FurysHealerToolset',H+'/furysdpstoolset/FurysDPSToolset']
more=dict(a.split('=',1) for a in sys.argv[3:])
old=more.pop('old',None)
if old: folders=[(old+'/'+os.path.basename(f) if os.path.isdir(old+'/'+os.path.basename(f)) else f) for f in folders]
path = game.plan(folders, 'en', sys.argv[2], script=sys.argv[1], **more)
r=subprocess.run([game.LUA, os.path.join(HERE, 'engine/boot.lua'), path], capture_output=True, text=True); print(r.stdout[-3000:], r.stderr[-800:])
