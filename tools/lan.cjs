const fs=require('fs')
const path='build/index.html'
const raw=fs.readFileSync(path,'utf8')
const marker='if (missing.length !== 0) {'
if(!raw.includes(marker)||!raw.includes('const GODOT_THREADS_ENABLED = false;'))throw Error('Check the single-thread Godot template')
const local=`// Single-threaded LAN demo uses no login, worklets or sensitive APIs.
 if(location.protocol==='http:' && /^192[.]168[.]\\d+[.]\\d+$/.test(location.hostname) && !GODOT_THREADS_ENABLED){
   const secure=missing.findIndex(x=>x.startsWith('Secure Context -'))
   if(secure>=0) missing.splice(secure,1)
 }
 `
fs.writeFileSync(path,raw.replace(marker,local+marker))
const js='build/index.js',src=fs.readFileSync(js,'utf8')
const worklet='GodotAudio.audioPositionWorkletPromise=ctx.audioWorklet.addModule(path)'
if(!src.includes(worklet))throw Error('Unexpected audio driver')
// 집 안 주소(http://192.168...)에서는 audioWorklet이 없다. 재생 위치를 재는 부품 없이도 소리가 나게 한다.
const probe='this._source.connect(this.getPositionWorklet());'
if(!src.includes(probe))throw Error('Unexpected sample driver')
fs.writeFileSync(js,src.replace(worklet,'if(ctx.audioWorklet){'+worklet+'}').replace(probe,'if(GodotAudio.ctx.audioWorklet){'+probe+'}'))

// Version network requests only. Godot mounts the pack at its original path.
const digest=file=>require('node:crypto').createHash('sha256').update(fs.readFileSync('build/'+file)).digest('hex').slice(0,16)
const versions={'index.pck':digest('index.pck'),'index.wasm':digest('index.wasm')}
const compiled=fs.readFileSync(js,'utf8')
const target='return fetch(file).then(function (response) {'
if(!compiled.includes(target)||!raw.includes('src="index.js"'))throw Error('Godot loader changed. Review resource versioning.')
// 엔진 파일은 20 MB씩 나눠 두고 이어 읽는다. 큰 파일을 한 번에 옮기지 못하는 도구가 있어서다.
const PART=20*1024*1024,wasm=fs.readFileSync('build/index.wasm'),parts=Math.ceil(wasm.length/PART)
for(let i=0;i<parts;i++)fs.writeFileSync('build/index.wasm.'+i,wasm.subarray(i*PART,(i+1)*PART))
const replacement='const giwaVersions='+JSON.stringify(versions)+';\n'+
 'const tag=giwaVersions[file];\n'+
 'const joined=async function(){const list=[];for(let i=0;i<'+parts+';i++)list.push(fetch("index.wasm."+i+"?v="+tag,{cache:"no-cache"}));'+
 'const got=await Promise.all(list);const bad=got.find(function(r){return !r.ok});if(bad)return bad;'+
 'return new Response(new ReadableStream({async start(c){try{for(const r of got){const q=r.body.getReader();for(;;){const x=await q.read();if(x.done)break;c.enqueue(x.value)}}c.close()}catch(e){c.error(e)}}}),{headers:{"content-type":"application/wasm"}})};\n'+
 'return (file==="index.wasm" ? joined() : fetch(tag ? file+"?v="+tag : file,{cache:"no-cache"})).then(function (response) {'
fs.writeFileSync(js,compiled.replace(target,replacement))
const html=fs.readFileSync(path,'utf8')
const rev=digest('index.js')
const boot='<script>\n'+
 'const giwaBuild="'+rev+'";\n'+
 'window.addEventListener("pageshow",async function(){try{\n'+
 'const res=await fetch(location.pathname,{cache:"no-store"});if(!res.ok)return;\n'+
 'const next=(await res.text()).match(/const giwaBuild="([a-f0-9]{16})"/);\n'+
 'if(next && next[1]!==giwaBuild){const url=new URL(location.href);if(url.searchParams.get("build")!==next[1]){url.searchParams.set("build",next[1]);location.replace(url)}}\n'+
 '}catch{ /* The current build can still run offline. */ }});\n</script>\n'
fs.writeFileSync(path,html.replace('<script src="index.js"></script>',boot+'<script src="index.js?v='+rev+'"></script>'))
fs.copyFileSync('tools/icon.png','build/icon.png')
