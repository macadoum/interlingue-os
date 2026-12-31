// Elm owns text, style ranges and history. This element bridges native
// editing and DOM ranges (UTF-16), without inserting document HTML.
class Paper extends HTMLElement {
  connectedCallback(){
    this.abort?.abort()
    this.abort=new AbortController()
    const on=(target,name,fn)=>target.addEventListener(name,fn,{signal:this.abort.signal})
    const syncSelection=()=>{
      if(this.composing||document.activeElement!==this)return
      const range=this.offsets()
      if(range&&range!==this.selectionOffsets){
        this.current=range
        this.send('paperselect',range)
      }
    }
    on(document,'selectionchange',syncSelection)
    on(document,'pointerdown',syncSelection)
    on(this,'keyup',syncSelection)
    on(this,'compositionstart',()=>{this.composing=true})
    on(this,'compositionend',()=>{this.composing=false;this.changed()})
    on(this,'input',()=>{if(!this.composing)this.changed()})
    on(this,'beforeinput',e=>{
      if(['insertParagraph','insertLineBreak'].includes(e.inputType)){
        e.preventDefault()
        this.insert('\n')
      }
    })
    on(this,'paste',e=>{
      if(!this.isContentEditable)return
      e.preventDefault()
      this.insert(e.clipboardData.getData('text/plain').replace(/\r\n?/g,'\n'))
    })
    on(this,'drop',e=>e.preventDefault())
    on(this,'keydown',e=>{
      const key=e.key.toLowerCase()
      if(this.isContentEditable&&(e.ctrlKey||e.metaKey)&&!e.altKey&&['b','i','u','z','y','f'].includes(key)){
        e.preventDefault()
        syncSelection()
        this.send('paperkey',key==='z'&&e.shiftKey?'y':key)
        if(key==='f')this.closest('.writer').querySelector('.toolbar input')?.focus()
      }
    })
  }
  disconnectedCallback(){this.abort?.abort()}
  send(name,detail){this.dispatchEvent(new CustomEvent(name,{detail}))}
  offsets(){
    const sel=getSelection()
    if(!sel.rangeCount)return null
    const r=sel.getRangeAt(0)
    if(!this.contains(r.commonAncestorContainer))return null
    const offset=(node,i)=>{
      const prefix=document.createRange()
      prefix.selectNodeContents(this)
      prefix.setEnd(node,i)
      return prefix.toString().length
    }
    return offset(r.startContainer,r.startOffset)+':'+offset(r.endContainer,r.endOffset)
  }
  insert(s){
    const [a,b]=(this.offsets()||this.current||'0:0').split(':').map(Number)
    const text=this.textContent.slice(0,a)+s+this.textContent.slice(b)
    const i=a+s.length
    this.send('paperchange',{text,selection:i+':'+i})
  }
  changed(){
    const text=this.textContent
    this.send('paperchange',{text,selection:this.offsets()||text.length+':'+text.length})
  }
  get selectionOffsets(){return this.current}
  set selectionOffsets(value){
    this.current=value
    if(document.activeElement===this||value.split(':')[0]!==value.split(':')[1])this.restore()
  }
  restore(){
    if(!this.isConnected||!this.isContentEditable)return
    const [a,b]=(this.current||'0:0').split(':').map(Number)
    const point=n=>{
      const walk=document.createTreeWalker(this,NodeFilter.SHOW_TEXT)
      let node
      while((node=walk.nextNode())){
        if(n<node.length||n===node.length&&!node.data.endsWith('\n'))return [node,n]
        n-=node.length
      }
      return [this,this.childNodes.length-Number(this.lastChild?.nodeName==='BR')]
    }
    if(this.offsets()===a+':'+b&&this.contains(getSelection().anchorNode)&&getSelection().anchorNode?.isConnected)return
    const range=document.createRange()
    range.setStart(...point(a))
    range.setEnd(...point(b))
    const selection=getSelection()
    selection.removeAllRanges()
    selection.addRange(range)
    const rect=range.getBoundingClientRect(),scroll=this.parentElement
    const bounds=scroll.getBoundingClientRect()
    if(rect.height&&rect.bottom>bounds.bottom)scroll.scrollTop+=rect.bottom-bounds.bottom+18
    if(rect.height&&rect.top<bounds.top)scroll.scrollTop+=rect.top-bounds.top-18
  }
  set sheetData(serialized){
    const {runs,font,size}=JSON.parse(serialized)
    const active=document.activeElement===this
    const selection=active?this.offsets():null
    this.style.fontFamily=font||'Georgia'
    this.style.fontSize=(size||18)+'px'
    const content=document.createDocumentFragment()
    let lineStart=true,paragraph
    for(const {text,style:s} of runs){
      for(const chunk of text.split(/(?<=\n)/)){
        const span=document.createElement('span')
        if(lineStart){
          paragraph=document.createElement('span')
          paragraph.className='paragraph'
          paragraph.style.textAlign=s.align||'left'
          if(s.list==='1')paragraph.classList.add('bullet')
          content.append(paragraph)
        }
        span.textContent=chunk
        Object.assign(span.style,{
          fontWeight:s.bold==='1'?'bold':'normal',fontStyle:s.italic==='1'?'italic':'normal',
          textDecoration:[s.underline==='1'?'underline':'',s.strike==='1'?'line-through':''].join(' ').trim()||'none',
          fontFamily:s.font||'Georgia',fontSize:(s.fontSize||18)+'px',color:s.ink||'#142642'
        })
        paragraph.append(span)
        lineStart=chunk.endsWith('\n')
      }
    }
    if(lineStart)content.append(document.createElement('br'))
    this.replaceChildren(content)
    if(active){
      if(selection)this.current=selection
      this.restore()
    }
  }
}
customElements.define('ie-paper',Paper)

// A single floating help bubble can escape clipped toolbars and small windows.
const bubble=document.createElement('aside')
bubble.id='os-tip'
bubble.setAttribute('role','tooltip')
bubble.hidden=true
document.body.append(bubble)
let owner,timer
function dismissTip(){
  clearTimeout(timer)
  bubble.hidden=true
  owner?.removeAttribute('aria-describedby')
  owner=null
}
function scheduleTip(e){
  const button=e.target.closest('[data-tip]')
  if(button===owner)return
  dismissTip()
  if(!button||!button.dataset.tip)return
  owner=button
  timer=setTimeout(()=>{
    if(!button.isConnected||!button.getClientRects().length)return dismissTip()
    const [title,...lines]=button.dataset.tip.split('\n')
    const heading=document.createElement('strong')
    heading.textContent=title
    bubble.replaceChildren(heading,...lines.map(s=>{
      const line=document.createElement('div')
      line.textContent=s
      return line
    }))
    button.setAttribute('aria-describedby',bubble.id)
    bubble.hidden=false
    const r=button.getBoundingClientRect()
    bubble.style.left=Math.max(5,Math.min(innerWidth-bubble.offsetWidth-6,r.left+5))+'px'
    bubble.style.top=(r.bottom+bubble.offsetHeight+10<innerHeight?r.bottom+6:Math.max(4,r.top-bubble.offsetHeight-6))+'px'
  },450)
}
document.addEventListener('pointerover',scheduleTip)
document.addEventListener('focusin',scheduleTip)
document.addEventListener('pointerout',e=>{if(owner&&!owner.contains(e.relatedTarget))dismissTip()})
for(const type of ['pointerdown','keydown','focusout','scroll'])document.addEventListener(type,dismissTip,true)
window.addEventListener('blur',dismissTip)
document.addEventListener('click',e=>{
  for(const menu of document.querySelectorAll('.wordMenus details[open]')){
    if(!menu.contains(e.target))menu.open=false
  }
},true)
document.addEventListener('click',e=>{
  const menu=e.target.closest('.wordDrop')?.parentElement
  if(menu)menu.open=false
})
document.addEventListener('keydown',e=>{
  if(e.key==='Escape')for(const menu of document.querySelectorAll('.wordMenus details[open]'))menu.open=false
})
