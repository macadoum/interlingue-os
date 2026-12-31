import test from 'node:test'
import assert from 'node:assert/strict'
import {execFileSync} from 'node:child_process'
import {mkdirSync} from 'node:fs'
import {createRequire} from 'node:module'

test('Chac · dénombrement des coups et positions spéciales',async()=>{
  const require=createRequire(import.meta.url)
  mkdirSync('test-results',{recursive:true})
  const binary=require.resolve('elm/bin/elm')
  const [cmd,...args]=process.platform==='win32'?[process.execPath,binary]:[binary]
  execFileSync(cmd,[...args,'make','tests/ChessRules.elm','--optimize','--output=test-results/chess-rules.js'])
  const {Elm}=require('../test-results/chess-rules.js')
  const rows=await new Promise(resolve=>Elm.ChessRules.init().ports.results.subscribe(resolve))
  assert.deepEqual(Object.fromEntries(rows),{
    initial:8902,castling:2039,'en passant':1,pin:1,promotion:1,stalemate:1,mate:1,'computer wins':1,repetition:1
  })
})
