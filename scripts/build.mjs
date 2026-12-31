import { copyFileSync, cpSync, readFileSync, writeFileSync } from 'node:fs'
import { load, validate } from './data.mjs'

const { entries, catalog } = validate(load())
const demo = entries.filter(entry => entry.demo)
if (!demo.some(entry => entry.id === catalog.initialConcept)) throw new Error('Concept initial absent de la démonstration')
// Keep source notes out of the page and prevent HTML from closing the script.
const flags = JSON.stringify({
  catalog,
  entries: demo.map(({ id, preferred, equivalents }) => ({ id, preferred, equivalents }))
}).replaceAll('<', '\\u003c')

cpSync('public', 'dist', { recursive: true })
copyFileSync('LICENSE', 'dist/LICENSE.txt')
const template = readFileSync('src/index.html', 'utf8')
writeFileSync('dist/index.html', template.replace('/*FLAGS*/', () => flags))
