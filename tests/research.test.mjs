import test from 'node:test'
import assert from 'node:assert/strict'
import { load, validate } from '../scripts/data.mjs'
import { matcher, rows, passages } from '../scripts/research.mjs'

test('les notices publiées documentent la langue, les droits et la consultation', () => {
  const data = load()
  for (const source of data.sources) {
    assert.ok(source.url)
    assert.equal(Boolean(source.sha256), source.automation === 'research.mjs')
  }
  const first = data.sources[0]
  first.languages = ['en', 'ia']
  assert.throws(() => validate(data), /languages/)
  first.languages = ['en', 'ie']
  first.consulted = '2026-02-31'
  assert.throws(() => validate(data), /date/)
})

test('recherche exacte, accents optionnels, famille et écart d’une lettre', () => {
  assert.ok(matcher('menú', 'exact')('Li MENU\u0301.'))
  assert.ok(!matcher('menu', 'exact')('menú'))
  assert.ok(matcher('menu', 'exact', true)('menú'))
  assert.ok(!matcher('file', 'exact')('files'))
  assert.ok(matcher('gard', 'contains')('gardar li file'))
  assert.ok(matcher('gardar li', 'contains')('Ples gardar li file.'))
  assert.ok(matcher('anular', 'near')('anullar'))
  assert.ok(!matcher('anular', 'near')('annullar'))
})

test('les passages conservent numéro, article, vue et texte', () => {
  const sample = { test: { articles: [{ id: 'a', title: 'T', blocks: [{ view: 4, text: 'Li file' }] }] } }
  assert.deepEqual([...passages(sample, matcher('file', 'exact'))], [['test', 'a', 4, 'T', 'Li file']])
})

test('les formats gardent les clés, les guillemets CSV et les contextes PO sans fuzzy', () => {
  const csv = rows('CSV', Buffer.from('en,ie\n"one, two","un, du"\n'))
  assert.equal(csv[0].locator, 'L2 · one, two')
  assert.equal(csv[0].text, 'un, du')
  assert.equal(rows('JSON', '{"@metadata": {}, "label":"test"}').length, 1)
  const po = rows('PO', Buffer.from(`msgctxt "test"
msgid "_A"
msgstr "_B"

#, fuzzy
msgid "C"
msgstr "D"

msgid "E"
msgstr ""
`))
  assert.equal(po.length, 1)
  assert.equal(po[0].locator, 'msgid "_A" · msgctxt "test"')
  assert.equal(po[0].text, '_B')
})
