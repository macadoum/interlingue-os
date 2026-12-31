// The selected media stays in this tab. Never serialize the file or its URL.
customElements.define('local-video',class extends HTMLElement {
  connectedCallback(){
    if(this.children.length)return
    const heading=document.createElement('h2')
    heading.textContent=this.dataset.heading
    const label=document.createElement('label')
    label.className='localVideo'
    label.textContent=this.dataset.label
    const file=document.createElement('input')
    file.type='file'
    file.accept='video/*'
    const player=document.createElement('video')
    player.controls=true
    player.playsInline=true
    const error=document.createElement('p')
    error.setAttribute('role','alert')
    player.onerror=()=>{error.textContent=this.dataset.error}
    file.onchange=()=>{
      if(!file.files[0])return
      this.release()
      error.textContent=''
      this.url=URL.createObjectURL(file.files[0])
      heading.textContent=file.files[0].name
      player.src=this.url
    }
    label.append(file)
    this.append(heading,label,player,error)
    this.observer=new MutationObserver(()=>{if(this.closest('.window')?.hidden)player.pause()})
    this.observer.observe(this.closest('.window'),{attributes:true,attributeFilter:['hidden']})
  }
  release(){
    if(this.url)URL.revokeObjectURL(this.url)
    this.url=null
  }
  disconnectedCallback(){
    this.observer?.disconnect()
    this.querySelector('video')?.pause()
    this.release()
    this.replaceChildren()
  }
})
