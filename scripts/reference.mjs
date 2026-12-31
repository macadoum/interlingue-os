import {writeFileSync,copyFileSync} from 'node:fs'
import {createHash} from 'node:crypto'

const xml=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')
const csv=s=>'"'+s.replaceAll('"','""')+'"'
const save=(ext,data)=>writeFileSync('dist/interlingue.'+ext,data)

export function reference(terms,entries,sources,ui){
  const domains={
    system:'panel theme classic flat resolution contrast fontSize layoutKey repeatKey test shortcutsKey speed double swap cursor sound volume mute tones network connect disconnect signal system storage tasks installed install uninstall date hour language region profile avatar access focusRing connection keyTest auto offline online removal display paper light color',
    browser:'web home back next library shop portal downloads go cart historyOpt privateTab address',
    file:'files notes bin folder docs text up props emptyBin openWith',
    office:'writer sheet bold italic underline font align left right center list replaceText preview ink cell row column formula sum avg insert chart',
    mail:'mail forum chat inbox sent recipient subject compose attach topic category quote edit publish contacts notification replyAll',
    chess:'chess boardChess piece king queen rook bishop knight pawn whites blacks square rankChess diagonal capture checkChess mate castle promotion drawChess moveChess',
    cards:'freecell playingCard deck ace two three four five six seven eight nine ten jack cardQueen cardKing hearts diamonds clubs spades suit redCard blackCard pile freeSlot foundation deal shuffle',
    games:'games mines mine flagMine reveal timer bestTime beginner intermediate expert victory defeat newGame snake food tail headSnake wall collision score best resumeGame startGame rulesGame vocabulary',
    tools:'calc lex calendar media paint reader terminal event reminder play pause progressBar pencil eraser rectangle circle zoom page command line'
  }
  const lookup=new Map(entries.map(e=>[e.id,e]))
  const records=terms.map(t=>{
    const k=t.id.replace(/^desktop\./,'')
    const e=lookup.get(t.id)
    const domain=t.domain??e?.domain??Object.keys(domains).find(d=>domains[d].split(' ').includes(k))??'ui'
    const context=t.context??e?.context??(ui['notion.'+k]||ui[k+'Info']||'Interlingue OS · '+ui['domain.'+domain]+' · '+t.ie)
    return {...e,...t,context,domain,variants:e?.variants??[],definition:t.definition??e?.definition??'',attestations:e?.attestations??[]}
  })
  const version='04-'+createHash('sha256').update(JSON.stringify({records,sources})).digest('hex').slice(0,10)
  const license='Interlingue OS · CC BY-SA 4.0 · https://github.com/macadoum/interlingue-os · hors extraits de tiers'
  copyFileSync('lexicon/LICENSE.md','dist/lexicon-license.txt')
  save('json',JSON.stringify({version,license,entries:records,sources},null,2))
  const fields=['id','ie','fr','en','domain','status','variants','definition','context','sample','source','attestations','version','license']
  save('csv',[fields.join(','),...records.map(r=>fields.map(k=>{
    const v=({...r,version,license})[k]??''
    return csv(typeof v==='string'?v:JSON.stringify(v))
  }).join(','))].join('\r\n')+'\r\n')
  save('tbx','<?xml version="1.0" encoding="UTF-8"?>\n<tbx xmlns="urn:iso:std:iso:30042:ed-2" type="TBX-Basic" style="dca" xml:lang="ie"><tbxHeader><fileDesc><sourceDesc><p>'+xml(license+' · '+version+' · pending')+'</p></sourceDesc></fileDesc></tbxHeader><text><body>\n'+records.map(r=>
    '<conceptEntry id="'+r.id+'"><descrip type="subjectField">'+r.domain+'</descrip><note>'+r.status+'</note>'+['ie','fr','en'].map(l=>'<langSec xml:lang="'+l+'">'+(r.equivalents?.[l]??[r[l]]).map(v=>'<termSec><term>'+xml(v)+'</term></termSec>').join('')+'</langSec>').join('')+'</conceptEntry>').join('\n')+'\n</body></text></tbx>')
  const q=JSON.stringify
  save('po','# '+license+' · '+version+'\nmsgid ""\nmsgstr ""\n"Language: ie\\n"\n"Content-Type: text/plain; charset=UTF-8\\n"\n\n'+records.map(r=>'#. '+r.status+'\n#, fuzzy\nmsgctxt '+q(r.id)+'\nmsgid '+q(r.equivalents?.en[0]??r.en)+'\nmsgstr '+q(r.ie)+'\n').join('\n'))
  return records.map(r=>({id:r.id,ie:r.ie,fr:r.fr,en:r.en,domain:r.domain,status:r.status,definition:r.definition,context:r.context,sample:r.sample??"",version,variants:r.variants.join(' · '),
    proof:[...r.attestations,...(r.source?[r.source]:[])].map(a=>{
      const s=sources.find(x=>x.id===a.sourceId)
      return {url:s.url,label:[s.reference,a.locator,a.msgid,a.location,a.form,a.sense].filter(Boolean).join(' · ')}
    })}))
}
