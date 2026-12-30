import { readFileSync } from 'node:fs'
import Ajv from 'ajv'
import addFormats from 'ajv-formats'

const read = path => JSON.parse(readFileSync(new URL('../' + path, import.meta.url), 'utf8'))
const ajv = addFormats(new Ajv({ strict: true, allErrors: true }))
const checks = {
  entries: ajv.compile(read('lexicon/schemas/entries.schema.json')),
  sources: ajv.compile(read('lexicon/schemas/sources.schema.json')),
  catalog: ajv.compile(read('locales/catalog.schema.json'))
}

export function load() {
  return {
    entries: read('lexicon/entries.json'),
    sources: read('lexicon/sources.json'),
    catalog: read('locales/ie.json')
  }
}

function index(records, name) {
  const ids = new Set()
  for (const { id } of records) {
    if (ids.has(id)) throw new Error(name + ' : doublon ' + id)
    ids.add(id)
  }
  return ids
}

export function validate(data) {
  for (const [name, check] of Object.entries(checks)) {
    if (!check(data[name])) throw new Error(ajv.errorsText(check.errors, { dataVar: name }))
  }
  const concepts = index(data.entries, 'entries')
  const sources = index(data.sources, 'sources')
  for (const { id, related, attestations } of data.entries) {
    for (const target of related) {
      if (target === id || !concepts.has(target)) throw new Error(id + ' : relation invalide ' + target)
    }
    for (const { sourceId } of attestations) {
      if (!sources.has(sourceId)) throw new Error(id + ' : source inconnue ' + sourceId)
    }
  }
  if (!concepts.has(data.catalog.initialConcept)) {
    throw new Error('initialConcept inconnu : ' + data.catalog.initialConcept)
  }
  return data
}
