import {readFileSync,writeFileSync,readdirSync} from 'node:fs'
import {createHash} from 'node:crypto'
const files=[...readdirSync('public'),'elm.js','index.html','dictionary.html','LICENSE.txt',
  'lexicon-license.txt','interlingue.json','interlingue.csv','interlingue.tbx','interlingue.po'].sort()
const hash=createHash('sha256')
for(const f of files) hash.update(f).update(readFileSync('dist/'+f))
writeFileSync('dist/sw.js',`const cacheName='ie-os-${hash.digest('hex').slice(0,16)}'
const paths=${JSON.stringify(files)}
self.addEventListener('install',e=>e.waitUntil(caches.open(cacheName).then(c=>c.addAll(paths))))
self.addEventListener('activate',e=>e.waitUntil((async()=>{
 for(const key of await caches.keys()) if(key.startsWith('ie-os-')&&key!==cacheName) await caches.delete(key)
 await clients.claim()
})()))
self.addEventListener('fetch',e=>{
 const url=new URL(e.request.url)
 if(url.origin!==location.origin||e.request.method!=='GET')return
 if(url.pathname===new URL(self.registration.scope).pathname)url.pathname+='index.html'
 e.respondWith(caches.open(cacheName).then(c=>c.match(url.href,{ignoreSearch:true})).then(r=>r||fetch(e.request)))
})`)
