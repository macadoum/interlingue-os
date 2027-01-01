import { copyFileSync, cpSync, readFileSync, writeFileSync } from 'node:fs'
import { load, validate } from './data.mjs'

const { entries, catalog, sources } = validate(load())
const read = file => JSON.parse(readFileSync(file, 'utf8'))
const ui = read('locales/desktop.ie.json')
const terms = entries.map(({id,preferred,equivalents,status}) =>
  ({id,ie:preferred,fr:equivalents.fr.join(' / '),en:equivalents.en.join(' / '),status}))
for(const item of read('lexicon/desktop.json')){
  const ie = ui[item.id.slice(8)]
  if(!ie || terms.some(t=>t.id===item.id) || item.status!=='pending') throw Error(item.id)
  terms.push({...item,ie})
}

for (const item of read('lexicon/suite.json')) {
  const {id,ie,fr,en,status}=item
  const key=id.slice(8)
  if(!id.startsWith('desktop.') || !ie || !fr || !en || status!=='pending' || key in ui || terms.some(t=>t.id===id)) throw Error(id)
  if(item.source && !sources.some(source=>source.id===item.source.sourceId)) throw Error(id)
  if(item.domain && (!item.definition || !item.context || !item.sample)) throw Error(id)
  ui[key]=ie
  terms.push(item)
}
for (const file of ['locales/suite.ie.json','locales/activities.ie.json']) for (const [k,v] of Object.entries(read(file))) {
  if(k in ui || !v) throw Error(k)
  ui[k]=v
}
import {reference} from './reference.mjs'
for(const [k,v] of Object.entries(read('locales/learn.ie.json'))){
  if(k in ui || !v) throw Error(k)
  ui[k]=v
}
for(const t of terms) if(t.sample && !ui['domain.'+t.domain]) throw Error(t.id)
const flags = JSON.stringify({ui:Object.entries(ui),terms:reference(terms,entries,sources,ui), slogan:catalog.slogan}).replaceAll('<', '\\u003c')
cpSync('public', 'dist', { recursive: true })
copyFileSync('LICENSE', 'dist/LICENSE.txt')
const template = readFileSync('src/index.html', 'utf8')
for(const page of ['index','dictionary']){
  writeFileSync('dist/'+page+'.html', template.replace('/*FLAGS*/',()=>flags).replace('/*PORTAL*/',String(page==='dictionary')))
}
