// Files, clipboard and explicit navigation are the browser's responsibility.
const report=key=>app.ports.feedback.send(key)
app.ports.transfer.subscribe(async ([operation,data])=>{
  try {
    switch(operation){
      case 'copy':
        await navigator.clipboard.writeText(JSON.stringify(data,null,2))
        report('copied')
        break
      case 'github': {
        const query=new URLSearchParams({template:'correction.yml',title:'[Correction] '+data.concept,...data})
        window.open('https://github.com/macadoum/interlingue-os/issues/new?'+query,'_blank','noopener,noreferrer')
        break
      }
      case 'export': {
        const anchor=document.createElement('a')
        anchor.href=URL.createObjectURL(new Blob([JSON.stringify({version:1,profile:data},null,2)],{type:'application/json'}))
        anchor.download='interlingue-os-v1.json'
        anchor.click()
        setTimeout(()=>URL.revokeObjectURL(anchor.href),1000)
        break
      }
      case 'import': {
        const picker=document.createElement('input')
        picker.type='file'
        picker.accept='.json'
        picker.onchange=async()=>{
          try {
            const file=picker.files[0]
            if(file.size>12000000)throw Error()
            const parsed=JSON.parse(await file.text())
            const candidate=parsed.version===1?parsed.profile:parsed.version===undefined?parsed:null
            if(!candidate||candidate.data!==undefined&&(!candidate.data||Array.isArray(candidate.data)||typeof candidate.data!=='object'||Object.values(candidate.data).some(v=>typeof v!=='string')))throw Error()
            app.ports.imported.send(candidate)
          }catch{report('badProfile')}
        }
        picker.click()
        break
      }
      case 'replace':
        localStorage.setItem(key,JSON.stringify(data))
        location.reload()
        break
    }
  } catch {report('fail')}
})
document.addEventListener('click',event=>{
  if(!document.querySelector('.inspectHint'))return
  const control=event.target.closest('button')
  if(!control||control.matches('.inspectHint,.start,.reviewMode'))return
  event.preventDefault()
  event.stopImmediatePropagation()
  app.ports.inspect.send(control.dataset.term||'')
},true)
if(location.protocol!=='file:' && 'serviceWorker' in navigator)
  navigator.serviceWorker.register('./sw.js').catch(()=>report('offlineError'))
