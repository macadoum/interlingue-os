import { load, validate } from './data.mjs'

const { entries, sources } = validate(load())
console.log(entries.length, 'concept(s),', sources.length, 'source(s), catalogue ie valide.')
