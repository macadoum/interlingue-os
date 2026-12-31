import test from 'node:test'
import assert from 'node:assert/strict'
import { chromium } from 'playwright-core'
import { mkdir } from 'node:fs/promises'

async function desktop(t, game) {
  const b = await chromium.launch()
  const p = await b.newPage({viewport:{width:1280,height:800},offline:!process.env.DESKTOP_URL})
  const errors = []
  p.on('pageerror', e => errors.push(e.message))
  t.after(async () => { await b.close(); assert.deepEqual(errors,[]) })
  await mkdir('test-results',{recursive:true})
  p.setDefaultTimeout(3500)
  await p.addInitScript(()=>{Math.random=()=>0})
  await p.goto(process.env.DESKTOP_URL || new URL('../dist/index.html',import.meta.url).href)
  const l = s=>p.locator(s)
  const open = async name=>{
    await l('.start').click()
    await l('.gameHeading').getByText('Ludes').waitFor()
    await l('.programs').getByRole('button',{name,exact:true}).click()
  }
  await open(game); await l(".playArea").waitFor()
  const snap = async cls=>{
    await p.mouse.move(5,5)
    await l('.window.'+cls).screenshot({path:'test-results/'+cls+'.png'})
    await l('.window.'+cls+' .toolbar button').filter({hasText:/^Auxilie$/}).click()
    await l('.dialog button').click()
  }
  return {p,l,open,snap}
}

test('Chac · les deux camps et la fiche de la tour',async t=>{
  const {l,snap}=await desktop(t,'Chac')
  assert.equal(await l('.sq').count(),64)
  assert.equal((await l('button.sq').allTextContents()).join(''),'♜♞♝♛♚♝♞♜'+'♟'.repeat(8)+'♙'.repeat(8)+'♖♘♗♕♔♗♘♖')
  assert.equal(await l('.whiteMan').count(),16)
  await l('button.sq').first().click()
  await l('.lesson').getByText('EN · Rook').waitFor()
  await snap('chess')
  await l('.chess select').selectOption('mate')
  await l('.definition').getByText(/salvar le/).waitFor()
  await l('.lex .title button').last().click()
  await l('.chess select option:checked').getByText('Vocabularium').waitFor({state:'attached'})
  await l('.lesson button').first().click()
  await l('.definition').getByText('Tour').waitFor()
  await l('.definition textarea').fill('Turre')
})

test('Liber celluls · 52 cartes distinctes et redistribution',async t=>{
  const {l,snap,p}=await desktop(t,'Liber celluls')
  const deck=()=>l('.playing').evaluateAll(cards=>cards.map(c=>c.title))
  const before=await deck()
  assert.equal(new Set(before).size,52)
  assert.equal(await l('.cascade').count(),8)
  assert.equal(await l('.slot').count(),8)
  await l('.playing[title="Dama de cordie"]').click({position:{x:12,y:12}})
  await l('.lesson').getByText('FR · Dame de cœur').waitFor()
  await snap('freecell')
  await l('.toolbar button').filter({hasText:/Mixter li cartes/}).click()
  await p.waitForFunction(title=>document.querySelector('.playing').title!==title,before[0]); assert.notDeepEqual(await deck(),before)
  assert.deepEqual((await deck()).sort(),before.sort())
})

test('Dragga-mines · drapeaux, défaite, victoire et temps sauvegardé',async t=>{
  const {l,p,snap,open}=await desktop(t,'Dragga-mines')
  const tiles=l('.tile')
  for(const [name,n] of [['Expert',480],['Intermediari',256],['Comensante',81]]){
    await l('.toolbar button').filter({hasText:name}).click()
    await p.waitForFunction(n=>document.querySelectorAll('.tile').length===n,n)
  }
  assert.equal(await tiles.evaluateAll(nodes=>new Set(nodes.map(v=>v.offsetLeft)).size),9)
  await tiles.nth(1).click({button:'right'})
  await l('.marked').waitFor()
  await tiles.nth(1).click({button:'right'})
  await tiles.first().click()
  await l('.seen').first().waitFor()
  // Fixed seed 1. First square excluded from each deal.
  let seed=1
  const mines=()=>new Set(Array.from({length:80},(_,i)=>[seed=seed*48271%2147483647,i+1]).sort(([a],[b])=>a-b).slice(0,10).map(pair=>pair[1]))
  const first=mines()
  await tiles.nth([...first][0]).click()
  await l('.boom').waitFor()
  await l('.toolbar button').filter({hasText:/Nov partie/}).click()
  await tiles.first().click()
  const second=mines()
  await tiles.nth([...second][0]).click({button:'right'})
  await p.waitForFunction(()=>Number([...document.querySelectorAll('.counters span')].at(-1).textContent)>=1)
  assert.ok(Number(await l('.counters span').last().textContent())>=1)
  await snap('mines')
  await tiles.evaluateAll((nodes,bombs)=>nodes.forEach((v,i)=>{if(!bombs.includes(i)) v.click()}),[...second])
  await l('.mines .status').getByText(/Victorie/).waitFor()
  await p.waitForFunction(()=>JSON.parse(localStorage['interlingue-os.v1']).data.xp==='60')
  const best=await l('.mineWrap strong').first().textContent()
  assert.match(best,/\d+ s/)
  await p.reload()
  await open('Dragga-mines')
  assert.equal(await l('.mineWrap strong').first().textContent(),best)
})

test('Serpente · croissance, pause, reprise, collision et record',async t=>{
  const {p,l,snap,open}=await desktop(t,'Serpente')
  await p.keyboard.press('ArrowRight')
  await l('.segment').nth(3).waitFor()
  await l('.pad .ArrowUp').click()
  await l('.toolbar button').filter({hasText:/Pausa/}).click()
  await snap('snake')
  await l('.toolbar button').filter({hasText:/Continuar/}).click()
  await open('Chac')
  await l('.snake .toolbar button').filter({hasText:/Continuar/}).waitFor()
  await l('.tasks button').last().click()
  await l('.snake .toolbar button').filter({hasText:/Continuar/}).click()
  await l('.snake .title button').first().click()
  await l('.snake').waitFor({state:'hidden'})
  await l('.tasks button').last().click()
  await l('.snake .toolbar button').filter({hasText:/Continuar/}).click()
  await l('.snakePanel').getByText('Defete').waitFor()
  await p.reload()
  await open('Serpente')
  await l('.snake .status').getByText(/resultate · 1/).waitFor()
  assert.equal(await l('.snakePanel div strong').last().textContent(),'1')
})
