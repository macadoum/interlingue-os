import { createHash } from 'node:crypto'
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import { join } from 'node:path'
import { parse } from 'csv-parse/sync'
import gettext from 'gettext-parser'
import { load, validate } from './data.mjs'

const cache = new URL('../.research/', import.meta.url)
const hash = data => createHash('sha256').update(data).digest('hex')

export function rows(format, data) {
  if (format === 'CSV') {
    return parse(data, { info: true, from_line: 2 }).map(({ record: [key, text], info }) =>
      ({ locator: 'L' + info.lines + ' · ' + key, key, text }))
  }
  if (format === 'JSON') {
    return Object.entries(JSON.parse(data)).filter(([k, v]) => !k.startsWith('@') && typeof v === 'string')
      .map(([key, text]) => ({ locator: key, key, text }))
  }
  if (format !== 'PO') throw new Error('Format non indexé ' + format)
  return Object.values(gettext.po.parse(data).translations).flatMap(Object.values)
    .filter(x => x.msgid && x.msgstr[0] && !x.comments?.flag?.includes('fuzzy'))
    .map(x => ({
      locator: 'msgid ' + JSON.stringify(x.msgid) +
        (x.msgctxt ? ' · msgctxt ' + JSON.stringify(x.msgctxt) : ''),
      key: [x.msgid, x.msgid_plural].filter(Boolean).join(' / '),
      text: x.msgstr.filter(Boolean).join(' / '),
      ref: x.comments?.reference?.split(/\s+/)[0]
    }))
}

function oneEdit(a, b) {
  if (a.length > b.length) return oneEdit(b, a)
  if (b.length - a.length > 1) return false
  let i = 0
  while (i < a.length && a[i] === b[i]) i++
  return a.slice(i + Number(a.length === b.length)) === b.slice(i + 1)
}

export function matcher(query, mode, fold) {
  function normalize(s) {
    const t = s.toLowerCase().normalize('NFC')
    return fold ? t.normalize('NFD').replace(/\p{M}/gu, '') : t
  }
  const q = normalize(query)
  return value => {
    const text = normalize(value)
    if (mode === 'contains') return text.includes(q)
    if (text === q) return true
    return (text.match(/[\p{L}\p{M}\d]+/gu) ?? []).some(word =>
      mode === 'near' ? oneEdit(word, q) : word === q)
  }
}

async function corpus(source, download) {
  const { id, sha256, url, format } = source
  const path = new URL(sha256, cache)
  const missing = !existsSync(path)
  if (missing && !download) return null
  let data
  if (missing) {
    if (!/^https:\/\/raw\.githubusercontent\.com\/[^/]+\/[^/]+\/[a-f0-9]{40}\//.test(url)) {
      throw new Error('URL non figée ' + id)
    }
    const response = await fetch(url, { redirect: 'error', signal: AbortSignal.timeout(30000) })
    if (!response.ok) throw new Error(id + ' HTTP ' + response.status)
    data = Buffer.from(await response.arrayBuffer())
  } else data = readFileSync(path)
  if (hash(data) !== sha256) throw new Error(id + ' : empreinte incorrecte')
  const result = rows(format, data)
  if (missing) {
    mkdirSync(cache, { recursive: true })
    writeFileSync(path, data, { flag: 'wx' })
  }
  return result
}

// Read the archive in place. A view number is not necessarily a printed folio.
export function* passages(issues, match) {
  for (const [issue, { articles }] of Object.entries(issues)) {
    for (const article of articles) {
      for (const { view, text } of article.blocks ?? []) {
        if (text && match(text)) yield [issue, article.id, view, article.title, text]
      }
    }
  }
}

async function main(args) {
  const { entries, sources } = validate(load())
  const flags = new Set(args.filter(x => x.startsWith('--')))
  const [query, ...extra] = args.filter(x => !x.startsWith('--'))
  const sourceId = args.find(x => x.startsWith('--source='))?.slice(9)
  const archive = args.find(x => x.startsWith('--archive='))?.slice(10)
  const selected = sources.filter(s => !sourceId || s.id === sourceId)
  const download = flags.has('--fetch')
  const check = flags.has('--check')
  if (!selected.length || extra.length || (!query && !download && !check) || (archive && (!query || sourceId)) ||
    [...flags].some(x => !['--fetch', '--check', '--fold', '--near', '--contains', '--source=' + sourceId, '--archive=' + archive].includes(x)) ||
    (flags.has('--near') && flags.has('--contains'))) {
    throw new Error('Usage : node scripts/research.mjs [--fetch] [--check] [--source=id|--archive=data] [--fold] [--near|--contains] "mot ou phrase"')
  }
  const match = matcher(query ?? '', flags.has('--near') ? 'near' : flags.has('--contains') ? 'contains' : 'exact', flags.has('--fold'))
  let checked = 0, manual = 0, missing = 0, files = 0
  const hits = new Set()
  if (archive) {
    for (const name of ['kosmoglott', 'bulletins', 'continuation_text', 'periodica_text']) {
      const path = join(archive, name + '.json')
      if (!existsSync(path)) {
        console.error('Archive absente', path)
        continue
      }
      for (const row of passages(JSON.parse(readFileSync(path, 'utf8')), match)) {
        console.log([name, ...row].join('\t'))
      }
    }
  }
  for (const s of selected) {
    const evidence = entries.flatMap(e => e.attestations.filter(a => a.sourceId === s.id))
    if (!s.sha256) {
      manual += evidence.length
      continue
    }
    const records = await corpus(s, download)
    if (!records) {
      if (check) throw new Error('Cache absent : ' + s.id + ' (lancer --fetch)')
      missing++
      continue
    }
    files++
    if (check) {
      const index = new Map(records.map(row => [row.locator, row.text]))
      for (const a of evidence) {
        if (!index.get(a.locator)?.includes(a.form)) throw new Error([s.id, a.locator, a.form].join(' · '))
        checked++
      }
    }
    if (query) for (const { locator, key, text, ref } of records) {
      if (match(key) || match(text) || (s.format === 'PO' &&
        [key, text].some(x => match(x.replace(/[_&]/g, ''))))) {
        hits.add([s.id, locator, text, ref].filter(Boolean).join('\t'))
      }
    }
  }
  if (query) {
    for (const e of entries) {
      const refs = e.attestations.filter(a => !sourceId || a.sourceId === sourceId)
      if (sourceId && !refs.length) continue
      if ([e.preferred, ...e.variants, ...Object.values(e.equivalents).flat(), ...refs.map(a => a.form)].some(match)) {
        console.log(e.id, e.preferred, '(' + e.status + ')', e.definition)
        for (const a of refs) console.log(' ', a.sourceId, a.locator, '→', a.form, a.sense)
      }
    }
    for (const hit of hits) console.log(hit)
  }
  console.error(files, 'fichiers locaux.', missing, 'absents.', check ? checked + ' attestations retrouvées, ' + manual + ' à contrôler sur pièce.' : '')
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) await main(process.argv.slice(2))
