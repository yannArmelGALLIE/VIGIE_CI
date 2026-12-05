import assert from 'node:assert/strict'
import { beforeEach, describe, it } from 'node:test'
import request from 'supertest'
import { seed, ids } from '../scripts/seed.js'
import { bearer, createMemoryDb, setup } from './helpers.js'

let ctx
beforeEach(async () => {
  ctx = await setup()
})

const get = (path, auth) => {
  const req = request(ctx.app).get(path)
  return auth ? req.set('Authorization', auth) : req
}

describe('référentiels', () => {
  it('lecture publique des entrées actives', async () => {
    assert.equal((await get('/api/v1/districts')).body.length, 2)
    assert.equal((await get('/api/v1/syndromes')).body.length, 1)
    const locs = (await get(`/api/v1/localities?district_id=${ctx.ref.d1}`)).body
    assert.deepEqual(locs.map((l) => l.name).sort(), ['Loc A1', 'Loc A2'])
  })

  it('jeton invalide sur route publique → 401', async () => {
    assert.equal((await get('/api/v1/districts', 'Bearer abc.def.ghi')).status, 401)
  })

  it('include_inactive réservé à l’admin', async () => {
    assert.equal((await get('/api/v1/districts?include_inactive=true')).status, 401)
    assert.equal((await get('/api/v1/districts?include_inactive=true', await bearer(ctx.app, 'sup'))).status, 403)
    assert.equal((await get('/api/v1/districts?include_inactive=true', await bearer(ctx.app, 'admin'))).status, 200)
  })

  it('écriture réservée à l’admin', async () => {
    const h = await bearer(ctx.app, 'sup')
    assert.equal((await request(ctx.app).post('/api/v1/districts').set('Authorization', h).send({ name: 'X' })).status, 403)
    assert.equal(
      (await request(ctx.app).post('/api/v1/syndromes').set('Authorization', h).send({ code: 'x_y', name: 'X' })).status,
      403,
    )
    assert.equal(
      (await request(ctx.app).patch(`/api/v1/localities/${ctx.ref.l1}`).set('Authorization', h).send({ name: 'X' }))
        .status,
      403,
    )
  })

  it('la désactivation masque l’entrée', async () => {
    const h = await bearer(ctx.app, 'admin')
    const r = await request(ctx.app).patch(`/api/v1/localities/${ctx.ref.l2}`).set('Authorization', h).send({ is_active: false })
    assert.equal(r.status, 200)
    assert.equal(r.body.is_active, false)
    assert.ok(!(await get('/api/v1/localities')).body.some((l) => l.name === 'Loc A2'))
    assert.ok((await get('/api/v1/localities?include_inactive=true', h)).body.some((l) => l.name === 'Loc A2'))
  })

  it('créations et conflits', async () => {
    const h = await bearer(ctx.app, 'admin')
    const post = (path, body) => request(ctx.app).post(path).set('Authorization', h).send(body)
    assert.equal((await post('/api/v1/districts', { name: 'District C' })).status, 201)
    assert.equal((await post('/api/v1/districts', { name: 'District A' })).status, 409)
    const loc = await post('/api/v1/localities', { district_id: ctx.ref.d2, name: 'Loc B2', latitude: 7.69, longitude: -5.03 })
    assert.equal(loc.status, 201, JSON.stringify(loc.body))
    assert.equal(loc.body.latitude, 7.69)
    assert.equal((await post('/api/v1/localities', { district_id: ctx.ref.d2, name: 'Loc B2' })).status, 409)
    assert.equal((await post('/api/v1/localities', { district_id: ctx.ref.d2, name: 'X', latitude: 120 })).status, 422)
    assert.equal((await post('/api/v1/syndromes', { code: 'acute_diarrhea', name: 'Diarrhée aiguë' })).status, 201)
    assert.equal((await post('/api/v1/syndromes', { code: 'fever_only', name: 'Doublon' })).status, 409)
    assert.equal((await post('/api/v1/syndromes', { code: 'Code Invalide', name: 'X' })).status, 422)
  })

  it('une localité avec des ASC ne change pas de district', async () => {
    const h = await bearer(ctx.app, 'admin')
    const r = await request(ctx.app).patch(`/api/v1/localities/${ctx.ref.l1}`).set('Authorization', h).send({ district_id: ctx.ref.d2 })
    assert.equal(r.status, 400)
  })

  it('identifiant mal formé → 404', async () => {
    const h = await bearer(ctx.app, 'admin')
    assert.equal((await request(ctx.app).patch('/api/v1/districts/pas-un-uuid').set('Authorization', h).send({})).status, 404)
  })
})

describe('seed de démonstration', () => {
  it('est relançable et cohérent', async () => {
    const db = await createMemoryDb()
    const first = await seed(db, { password: 'Demo-test-1', log: () => {} })
    const second = await seed(db, { password: 'Demo-test-1', log: () => {} })
    assert.ok(first > 0)
    assert.equal(second, 0)
    const { rows } = await db.query('SELECT count(*) AS n FROM identity.localities WHERE district_id = $1', [
      ids.district('Bouaké Nord-Ouest'),
    ])
    assert.ok(Number(rows[0].n) >= 8)
    const codes = (await db.query('SELECT code FROM identity.syndromes ORDER BY code')).rows.map((r) => r.code)
    assert.deepEqual(codes, ['acute_diarrhea', 'fever_cough', 'fever_only', 'fever_rash'])
  })
})
