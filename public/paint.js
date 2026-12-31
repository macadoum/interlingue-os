// Elm owns the drawing commands and history. The canvas bridges native pointer
// capture, pixel operations and PNG encoding, including for old IEOS/2 files.
{
const W=700,H=340
function flood(ctx,x,y,color){
  const image=ctx.getImageData(0,0,W,H)
  const pixels=new Uint32Array(image.data.buffer)
  const start=y*W+x, before=pixels[start]
  ctx.fillStyle=color
  ctx.fillRect(x,y,1,1)
  const after=new Uint32Array(ctx.getImageData(x,y,1,1).data.buffer)[0]
  if(before===after)return
  const queue=new Int32Array(W*H)
  let n=0
  function visit(i){
    if(pixels[i]!==before)return
    pixels[i]=after
    queue[n++]=i
  }
  visit(start)
  for(let j=0;j<n;j++){
    const i=queue[j]
    if(i%W)visit(i-1)
    if(i%W<W-1)visit(i+1)
    if(i>=W)visit(i-W)
    if(i+W<pixels.length)visit(i+W)
  }
  ctx.putImageData(image,0,0)
}

function decode(raw){
  if(raw.startsWith('{')){
    try{return JSON.parse(raw)}catch{return null}
  }
  const [tool,color,width,...coords]=raw.split(' ')
  return {tool,color,width:+width,points:coords.map(Number)}
}

function render(ctx,command){
  if(!command)return
  const {tool,color,width,points,alpha=100,fill,caption='',fontSize=24}=command
  if(!Array.isArray(points)||points.length<4||!points.every(Number.isFinite))return
  const [x,y]=points,u=points.at(-2),v=points.at(-1),dx=u-x,dy=v-y
  if(tool==='bucket'){
    if(Number.isInteger(x)&&Number.isInteger(y)&&x>=0&&x<W&&y>=0&&y<H)flood(ctx,x,y,color)
    return
  }
  ctx.save()
  ctx.lineWidth=width
  ctx.lineCap=ctx.lineJoin='round'
  ctx.strokeStyle=ctx.fillStyle=color
  ctx.globalAlpha=alpha/100
  ctx.beginPath()
  if(points.length===4&&!dx&&!dy&&['pencil','brushTip','eraser','line'].includes(tool)){
    ctx.arc(x+.5,y+.5,ctx.lineWidth/2,0,Math.PI*2)
    ctx.fill()
    ctx.restore()
    return
  }
  const cx=x+dx/2,cy=y+dy/2
  switch(tool){
    case 'textTool':
      ctx.font=fontSize+'px Arial'
      ctx.textBaseline='top'
      ctx.fillText(caption,u,v)
      break
    case 'circle':
      ctx.ellipse(cx,cy,Math.abs(dx/2),Math.abs(dy/2),0,0,Math.PI*2)
      break
    case 'rectangle':
      ctx.lineJoin='miter'
      ctx.rect(x,y,dx,dy)
      break
    case 'triangle':
      ctx.moveTo(cx,y);ctx.lineTo(u,v);ctx.lineTo(x,v);ctx.closePath()
      break
    case 'starShape':
      for(let i=0;i<10;i++){
        const angle=i*Math.PI/5,r=i%2 ? .43 : 1
        ctx.lineTo(cx+Math.sin(angle)*r*dx/2,cy-Math.cos(angle)*r*dy/2)
      }
      ctx.closePath()
      break
    case 'arrowShape':{
      const angle=Math.atan2(dy,dx),r=Math.min(Math.hypot(dx,dy)*.5,12+width*2)
      ctx.moveTo(x,y);ctx.lineTo(u,v)
      for(const a of [angle+.48,angle-.48]){
        ctx.moveTo(u,v);ctx.lineTo(u-r*Math.cos(a),v-r*Math.sin(a))
      }
      break
    }
    default:
      ctx.moveTo(x,y)
      for(let i=2;i<points.length;i+=2)ctx.lineTo(points[i],points[i+1])
  }
  if(fill)ctx.fill()
  ctx.stroke()
  ctx.restore()
}

class PaintSurface extends HTMLElement {
  static get observedAttributes(){return ['data-strokes']}
  connectedCallback(){
    if(this.surface)return
    const canvas=document.createElement('canvas')
    canvas.width=W;canvas.height=H;canvas.tabIndex=0
    canvas.setAttribute('aria-label',this.dataset.label)
    this.surface=canvas
    this.ctx=canvas.getContext('2d',{willReadFrequently:true})
    this.append(canvas)
    this.redraw()
    const emit=(type,detail)=>this.dispatchEvent(new CustomEvent(type,{detail}))
    const point=e=>{
      const r=canvas.getBoundingClientRect()
      const x=Math.max(0,Math.min(W-1,Math.floor((e.clientX-r.left)*W/r.width)))
      const y=Math.max(0,Math.min(H-1,Math.floor((e.clientY-r.top)*H/r.height)))
      const readout=this.closest('.artStudio').querySelector('.paintPoint')
      readout.textContent=x+', '+y+' px'
      return [x,y]
    }
    canvas.oncontextmenu=e=>e.preventDefault()
    canvas.onpointerdown=e=>{
      if(this.gesture||![0,2].includes(e.button))return
      e.preventDefault()
      canvas.focus({preventScroll:true})
      const [x,y]=point(e)
      const {tool,ink,paper,size,opacity,fill,caption,fontSize}=this.dataset
      if(tool==='pipette'){
        const rgb=this.ctx.getImageData(x,y,1,1).data.slice(0,3)
        emit('pickink','#'+[...rgb].map(n=>n.toString(16).padStart(2,'0')).join(''))
        return
      }
      if(tool==='textTool'&&!caption.trim()){
        this.closest('.artStudio').querySelector('.caption').focus()
        return
      }
      const color=tool==='eraser'||e.button===2?paper:ink
      const width=+size*(tool==='brushTip'?3:tool==='eraser'?4:1)
      const alpha=['eraser','bucket'].includes(tool)?100:+opacity
      const command={tool,color,width,alpha,fill:fill==='1',points:[x,y,x,y]}
      if(tool==='textTool')Object.assign(command,{caption,fontSize:+fontSize})
      if(tool==='bucket'){emit('stroke',JSON.stringify(command));return}
      canvas.setPointerCapture(e.pointerId)
      this.gesture={id:e.pointerId,command,base:this.ctx.getImageData(0,0,W,H)}
      render(this.ctx,command)
    }
    const move=e=>{
      let [u,v]=point(e)
      if(this.gesture?.id!==e.pointerId)return
      const {command,base}=this.gesture
      const {points,tool}=command
      const [x,y]=points
      if(['pencil','brushTip','eraser'].includes(tool)){
        if(u===points.at(-2)&&v===points.at(-1))return
        points.push(u,v)
      }else{
        if(e.shiftKey&&tool!=='textTool'){
          if(['arrowShape','line'].includes(tool)){
            if(Math.abs(x-u)>Math.abs(y-v))v=y
            else u=x
          }else{
            const r=Math.min(Math.abs(u-x),Math.abs(v-y))
            u=x+Math.sign(u-x)*r;v=y+Math.sign(v-y)*r
          }
        }
        points[2]=u;points[3]=v
      }
      this.ctx.putImageData(base,0,0)
      render(this.ctx,command)
    }
    canvas.onpointermove=move
    canvas.onpointerup=e=>{
      if(this.gesture?.id!==e.pointerId)return
      move(e)
      const raw=JSON.stringify(this.gesture.command)
      this.gesture=null
      emit('stroke',raw)
    }
    canvas.onlostpointercapture=canvas.onpointercancel=()=>{
      if(this.gesture)this.redraw()
    }
  }
  attributeChangedCallback(){if(this.surface)this.redraw()}
  redraw(){
    this.gesture=null
    this.ctx.fillStyle='white'
    this.ctx.fillRect(0,0,W,H)
    let list
    try{list=JSON.parse(this.dataset.strokes||'[]')}catch{return}
    if(!Array.isArray(list))return
    for(const raw of list.reverse()){
      if(typeof raw==='string')render(this.ctx,decode(raw))
    }
  }
}
customElements.define('ie-canvas',PaintSurface)
document.addEventListener('click',e=>{
  const button=e.target.closest('.artStudio [data-term="png"]')
  if(!button||e.defaultPrevented)return
  const drawing=button.closest('.artStudio').querySelector('ie-canvas')
  drawing.surface.toBlob(blob=>{
    if(!blob)return
    const a=document.createElement('a')
    a.href=URL.createObjectURL(blob)
    a.download=drawing.dataset.filename.replace(/\.iep$/i,'')+'.png'
    a.click()
    setTimeout(()=>URL.revokeObjectURL(a.href),30000)
  })
})
}
