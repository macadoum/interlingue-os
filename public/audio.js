// Audio output only. The Elm clock drives transport and volume.
let context, channel
app.ports.sound.subscribe(([kind,volume,offset])=>{
  if(kind!=='test' && channel){channel.stop(); channel=null}
  if(!volume || kind==='stop')return
  context ??= new AudioContext()
  context.resume()
  const gain=context.createGain()
  gain.connect(context.destination)
  gain.gain.value=volume/100
  if(kind==='test'){
    const beep=context.createOscillator()
    beep.frequency.value=720
    beep.connect(gain)
    gain.gain.setTargetAtTime(0,context.currentTime,.03)
    beep.start()
    beep.stop(context.currentTime+.2)
    return
  }
  const buffer=context.createBuffer(1,context.sampleRate*3,context.sampleRate)
  const data=buffer.getChannelData(0)
  let last=0
  for(let i=0;i<data.length;i++){
    const noise=Math.random()*2-1
    last=last*.985+noise*.015
    data[i]=kind==='wind'?last*(.65+.32*Math.sin(i/context.sampleRate*2*Math.PI/3)):noise*(Math.random()<.001?.48:.045)
  }
  channel=context.createBufferSource()
  channel.buffer=buffer
  channel.loop=true
  channel.connect(gain)
  channel.start(0,offset%3)
})
