import {pathToFileURL} from 'node:url'
import {createServer} from 'node:http'
import {readFile} from 'node:fs/promises'
export const server=createServer(async(req,res)=>{
  const path=req.url==='/'?'/index.html':req.url
  const mime={webmanifest:'application/manifest+json',json:'application/json',csv:'text/csv',po:'text/plain',tbx:'application/xml',html:'text/html',css:'text/css',js:'text/javascript',svg:'image/svg+xml',txt:'text/plain'}[path.split('.').pop()]
  try{
    if(!/^\/[\w.-]+$/.test(path)||!mime) throw Error()
    const bytes=await readFile(new URL('../dist'+path,import.meta.url))
    res.writeHead(200,{'Content-Type':mime+'; charset=utf-8','Cache-Control':'no-store'})
    res.end(bytes)
  }catch{res.writeHead(404).end()}
})
if(import.meta.url===pathToFileURL(process.argv[1]).href) server.listen(8071,'127.0.0.1',()=>console.log('http://127.0.0.1:8071'))
