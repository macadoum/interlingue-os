import test from 'node:test'
import assert from 'node:assert/strict'
import { chromium } from 'playwright-core'
import { load } from '../scripts/data.mjs'

test('Elm charge le lexique local et change de concept au clavier', async t => {
  const { entries: all, catalog } = load()
  const entries = all.filter(entry => entry.demo)
  const browser = await chromium.launch()
  t.after(() => browser.close())
  const page = await browser.newPage({ offline: true })
  page.setDefaultTimeout(5000)
  const errors = []
  page.on('pageerror', error => errors.push(error.message))
  await page.goto(new URL('../dist/index.html', import.meta.url).href)
  assert.equal(await page.locator('html').getAttribute('lang'), 'ie')
  assert.equal(await page.locator('h2').textContent(), catalog.notice)
  assert.equal(await page.locator('code').textContent(), catalog.initialConcept)
  const buttons = page.getByRole('button')
  assert.deepEqual(await buttons.allTextContents(), entries.map(entry => entry.preferred))
  const index = entries.findIndex(entry => entry.id !== catalog.initialConcept)
  assert.ok(index >= 0)
  const next = entries[index]
  await buttons.nth(index).press('Enter')
  await page.getByText(next.id, { exact: true }).waitFor()
  assert.equal(await buttons.nth(index).getAttribute('aria-pressed'), 'true')
  for (const language of ['fr', 'en']) {
    assert.equal(await page.locator('span[lang=' + language + ']').textContent(),
      language.toUpperCase() + ' · ' + next.equivalents[language][0])
  }
  assert.deepEqual(errors, [])
})
