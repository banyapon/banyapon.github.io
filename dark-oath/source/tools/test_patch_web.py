from playwright.sync_api import sync_playwright
from pathlib import Path
import json,time
root=Path.cwd().parent
with sync_playwright() as p:
 browser=p.chromium.launch(headless=True,args=['--enable-webgl','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 page=browser.new_page(viewport={'width':1280,'height':720})
 messages=[]
 page.on('console',lambda msg: messages.append(msg.type+': '+msg.text))
 page.on('pageerror',lambda err: messages.append('ERROR: '+str(err)))
 def serve(route):
  filename=route.request.url.rsplit('/',1)[-1].split('?')[0]
  f=root/'bundle'/filename
  if f.is_file(): route.fulfill(status=200,body=f.read_bytes(),headers={'Access-Control-Allow-Origin':'*','Content-Type':'application/json' if filename.endswith('.json') else 'application/octet-stream'})
  else: route.fulfill(status=404)
 page.route('https://banyapon.github.io/dark-oath/bundle/**',serve)
 page.goto('http://127.0.0.1:8765/',wait_until='networkidle',timeout=120000)
 page.wait_for_timeout(5000)
 page.screenshot(path=str(root/'build/act2-web-before.png'))
 page.mouse.click(1160,40)
 deadline=time.time()+140
 while not any('PATCH_INSTALLED' in m or 'PATCH_FAILED' in m for m in messages) and time.time()<deadline:
  page.wait_for_timeout(1000)
  page.screenshot(path=str(root/'build/act2-web-progress.png'))
 assert any('PATCH_INSTALLED' in m for m in messages), messages[-15:]
 page.screenshot(path=str(root/'build/act2-web-after.png'))
 page.evaluate("data => localStorage.setItem('dark_oath_save_v2',data)", (root/'build/act1-complete-test.json').read_text())
 messages.clear()
 page.reload(wait_until='networkidle',timeout=120000)
 page.wait_for_timeout(5000)
 page.screenshot(path=str(root/'build/act2-web-reload.png'))
 assert any('PATCH_INSTALLED' in m for m in messages), 'Patch cache not restored'
 page.mouse.click(640,466)
 page.wait_for_timeout(12000)
 page.screenshot(path=str(root/'build/act2-web-continue.png'))
 assert any('DARK_OATH_READY' in m for m in messages), messages[-15:]
 assert not any('SCRIPT ERROR' in m for m in messages), messages[-15:]
 (root/'build/act2-browser.log').write_text('\n'.join(messages),encoding='utf-8')
 print('\n'.join(messages[-30:]))
 browser.close()
