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

test('Liber celluls · coup interdit, cellule, reprise, annulation et indice',async t=>{
  const {p,l,open}=await desktop(t,'Liber celluls')
  const top=i=>l('[data-pile="'+i+'"] button').last()
  const id=await top(0).getAttribute('data-card')
  await top(0).press('Enter')
  await top(12).click()
  assert.equal(await top(0).getAttribute('data-card'),id)
  await l('[data-pile="8"] .target').click()
  await p.waitForFunction(()=>JSON.parse(localStorage['interlingue-os.v1']).data['free.board'])
  await p.reload()
  await open('Liber celluls')
  assert.equal(await top(8).getAttribute('data-card'),id)
  await l('.freecell [data-term="edit.undo"]').click()
  await l('[data-pile="8"] .freeEmpty').waitFor()
  assert.equal(await top(0).getAttribute('data-card'),id)
  await l('.freecell [data-term=freeHint]').click()
  await l('.hinted').click()
  await l('.freecell [data-term="edit.undo"]:enabled').waitFor()
})

test('Liber celluls · rejouer une partie légale et compléter les fondations',async t=>{
  const {p,l,open}=await desktop(t,'Liber celluls')
  // Seed 1. Each move encodes source * 1024 + length * 16 + destination.
  const path=[1,2072,2071,7202,7197,7190,2103,5138,1049,1050,1042,1040,3089,
    3089,3093,3101,10259,5152,5146,5149,7197,5147,5151,6175,3093,3103,10271,
    1050,1053,11283,7195,7197,9245,3101,4114,1044,1040,7185,1063,5145,7218,
    71,17,31,33,23,21,28,3088,3100,6163,6161,6172,10268,8220,5148,2076,7196,
    28,6167,6162,6174,9246,3102,4135,4120,4127,4126,11294,7198,2078,7199,
    2079,7198,2078,1054,7199,7196,4124,2112,2077]
  await l('.freecell [data-term=freeHint]').click()
  await l('.hinted').click()
  await p.waitForFunction(()=>JSON.parse(localStorage['interlingue-os.v1']).data['free.board'])
  await p.evaluate(path=>{
    const profile=JSON.parse(localStorage['interlingue-os.v1'])
    profile.data['free.board']=JSON.stringify(path)
    localStorage['interlingue-os.v1']=JSON.stringify(profile)
  },path)
  await p.reload()
  await open('Liber celluls')
  await l('[data-term=finishGame]').click()
  await l('.slotLabels').getByText(/52\/52/).waitFor()
  assert.equal(await l('.cascade .playing').count(),0)
  await l('.freecell [data-term="edit.undo"]').click()
  await l('.slotLabels').getByText(/51\/52/).waitFor()
})

test('Chac · partie contre le programme, suggestion, reprise, annulation et noirs',async t=>{
  const {p,l,open}=await desktop(t,'Chac')
  const sq=name=>l('[data-coord="'+name+'"]')
  const tool=k=>l('.chess [data-term="'+k+'"]').click()
  await sq('e2').click()
  await l('.legalMove[data-coord=e4]').waitFor()
  assert.equal(await l('.legalMove').count(),2)
  await sq('e4').click()
  await l('.moveLog span').nth(1).waitFor()
  assert.equal(await sq('e4').textContent(),'♙')
  const played=await l('.moveLog').textContent()
  await p.reload()
  await open('Chac')
  assert.equal(await l('.moveLog').textContent(),played)
  await tool('hintGame')
  await l('.suggestion').waitFor()
  await p.mouse.move(2,2)
  await l('.window.chess').screenshot({path:'test-results/chess-play.png'})
  await tool('edit.undo')
  await l('.moveLog').waitFor({state:'detached'})
  assert.equal(await sq('e2').textContent(),'♙')
  await tool('playBlack')
  await l('.moveLog span').first().waitFor()
  assert.equal(await l('.sq').first().getAttribute('data-coord'),'h1')
  await sq('d7').click()
  await sq('d5').click()
  await l('.moveLog span').nth(2).waitFor()
})
