import test from 'node:test'
import assert from 'node:assert/strict'
import {chromium} from 'playwright-core'

async function desktop(t){
 const b=await chromium.launch()
 const p=await b.newPage({viewport:{width:1440,height:890},offline:!process.env.DESKTOP_URL})
 const errors=[]
 p.on('pageerror',e=>errors.push(e.message))
 t.after(async()=>{await b.close();assert.deepEqual(errors,[])})
 p.setDefaultTimeout(2600)
 await p.goto(process.env.DESKTOP_URL||new URL('../dist/index.html',import.meta.url).href)
 const l=s=>p.locator(s)
 const click=s=>l(s).click()
 const btn=(s,k)=>l(s).getByRole('button',{name:k,exact:true}).click()
 const launch=async k=>{await click('.start');await btn('.programs',k)}
 const close=s=>btn(s+' .title','Cluder')
 const ok=()=>click('.dialog [type=submit]')
 const save=async(s,name)=>{await btn(s,'Gardar');await l('.dialog input').fill(name);await ok();await l('.dialog').waitFor({state:'detached'})}
 const wait=()=>p.waitForTimeout(70)
 return {p,l,click,btn,launch,close,ok,save,wait}
}

test('Paramètres, profil et restauration',async t=>{
 const {p,l,click,btn,launch,close,ok,wait}=await desktop(t)
 await launch('Panel de configuration')
 const tab=k=>btn('.panel .side',k)
 await l('.panel select').nth(3).selectOption('flat')
 await btn('.panel','Applicar')
 await l('.desktop.flat').waitFor()
 await tab('Tastatura')
 await btn('.keypad','á')
 await wait()
 assert.match(await l('.panel textarea').inputValue(),/á/)
 await tab('Mus')
 await l('.testarea').dblclick()
 await l('.panel').getByText('Duplic clic reconosset!').waitFor()
 await tab('Son')
 await btn('.panel','Provar')
 await tab('Rete')
 await l('.panel .card').filter({hasText:'Montes'}).getByRole('button').click()
 await l('.toast').filter({hasText:'debil'}).waitFor()
 await tab('Sistema')
 await l('.installed .line').filter({hasText:'Terminal'}).getByRole('button').click()
 await l('.installed .line').filter({hasText:'Terminal'}).getByRole('button',{name:'Installar',exact:true}).waitFor()
 await p.reload()
 await l('.flat').waitFor()
 await launch('Explorator de files')
 await l('.listing button').first().click()
 await btn('.files','Deleter')
 await ok()
 await launch('Paper-corb')
 await btn('.bin','Restituer')
 await l('.listing').getByText('Benevenit.txt').waitFor()
})
