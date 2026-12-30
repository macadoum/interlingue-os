import test from 'node:test'
import assert from 'node:assert/strict'
import { load, validate } from '../scripts/data.mjs'

test('les concepts et sources doivent être uniques', () => {
  const data = load()
  data.entries.push(data.entries[0])
  assert.throws(() => validate(data), /doublon/)
  const source = { id: 'test', reference: 'Test', usage: 'reference_only', rights: 'Test' }
  assert.throws(() => validate({ ...load(), sources: [source, source] }), /sources : doublon/)
})

test('les relations et le catalogue doivent pointer vers des concepts existants', () => {
  const data = load()
  data.entries[0].related = ['invalid.missing']
  assert.throws(() => validate(data), /relation invalide/)
  assert.throws(() => validate({ ...load(), catalog: { ...data.catalog, initialConcept: 'invalid.missing' } }), /initialConcept/)
})

test('une attestation exige une source connue et ne valide pas le terme', () => {
  const data = load()
  const term = data.entries[0]
  Object.assign(term, { origin: 'attested', demo: false, status: 'pending', attestations: [] })
  assert.throws(() => validate(data), /attestations/)
  term.attestations.push({ sourceId: 'test', locator: '1', form: term.preferred, sense: 'Test' })
  assert.throws(() => validate(data), /source inconnue/)
  data.sources.push({ id: 'test', reference: 'Test', usage: 'reference_only', rights: 'Test' })
  term.attestations.push({ ...term.attestations[0], locator: '2' })
  assert.equal(validate(data).entries[0].status, 'pending')
})

test('le schéma distingue démonstration et validation éditoriale', () => {
  const data = load()
  Object.assign(data.entries[0], { demo: true, status: 'validated' })
  assert.throws(() => validate(data), /status/)
})

test('ie est la langue cible, fr et en sont obligatoires et les autres extensibles', () => {
  const data = load()
  data.entries[0].equivalents.de = ['Test']
  validate(data)
  data.catalog.language = 'ia'
  assert.throws(() => validate(data), /language/)
  data.catalog.language = 'ie'
  delete data.entries[0].equivalents.fr
  assert.throws(() => validate(data), /fr/)
})
