import assert from 'node:assert/strict'
import { beforeEach, describe, it } from 'node:test'
import request from 'supertest'
import { bearer, login, setup } from './helpers.js'

let ctx
let admin
beforeEach(async () => {
  ctx = await setup()
  admin = await bearer(ctx.app, 'admin')
})

const newUser = (over = {}) => ({
  username: 'nouvel_asc',
  full_name: 'Nouvel ASC',
  password: 'Motdepasse-1',
  role: 'asc',
  ...over,
})

describe('gestion des comptes', () => {
  it('réservée à l’admin', async () => {
    for (const username of ['asc', 'sup']) {
      const h = await bearer(ctx.app, username)
      assert.equal((await request(ctx.app).get('/api/v1/users').set('Authorization', h)).status, 403)
      assert.equal((await request(ctx.app).post('/api/v1/users').set('Authorization', h).send(newUser())).status, 403)
    }
    assert.equal((await request(ctx.app).get('/api/v1/users')).status, 401)
  })

  it('liste paginée sans hash', async () => {
    const r = await request(ctx.app).get('/api/v1/users?page_size=2').set('Authorization', admin)
    assert.equal(r.status, 200)
    assert.equal(r.body.total, 3)
    assert.equal(r.body.page_size, 2)
    assert.equal(r.body.total_pages, 2)
    assert.equal(r.body.items.length, 2)
    for (const u of r.body.items) assert.ok(!('password_hash' in u) && !('password' in u))
  })

  it('filtre par rôle et recherche', async () => {
    const r = await request(ctx.app).get('/api/v1/users?role=asc&q=as').set('Authorization', admin)
    assert.deepEqual(r.body.items.map((u) => u.username), ['asc'])
  })

  it('crée un ASC cohérent', async () => {
    const r = await request(ctx.app)
      .post('/api/v1/users')
      .set('Authorization', admin)
      .send(newUser({ district_id: ctx.ref.d1, locality_id: ctx.ref.l2 }))
    assert.equal(r.status, 201, JSON.stringify(r.body))
    assert.ok(!('password_hash' in r.body))
    const body = await login(ctx.app, 'nouvel_asc', 'Motdepasse-1')
    assert.equal(body.user.locality_id, ctx.ref.l2)
  })

  it('refuse les rattachements incohérents', async () => {
    const cases = [
      newUser(),
      newUser({ district_id: ctx.ref.d1 }),
      newUser({ district_id: ctx.ref.d1, locality_id: ctx.ref.l3 }),
      newUser({ role: 'supervisor', district_id: ctx.ref.d1, locality_id: ctx.ref.l1 }),
      newUser({ role: 'admin', district_id: ctx.ref.d1 }),
    ]
    for (const body of cases) {
      const r = await request(ctx.app).post('/api/v1/users').set('Authorization', admin).send(body)
      assert.equal(r.status, 400, JSON.stringify(body))
      assert.equal(r.body.error.code, 'BUSINESS_RULE_VIOLATION')
    }
  })

  it('nom d’utilisateur unique (insensible à la casse)', async () => {
    const r = await request(ctx.app)
      .post('/api/v1/users')
      .set('Authorization', admin)
      .send(newUser({ username: 'SUP', role: 'supervisor', district_id: ctx.ref.d1 }))
    assert.equal(r.status, 409)
  })

  it('l’admin ne retire pas ses propres droits', async () => {
    const r = await request(ctx.app)
      .patch(`/api/v1/users/${ctx.ref.users.admin}`)
      .set('Authorization', admin)
      .send({ is_active: false })
    assert.equal(r.status, 400)
  })

  it('change un mot de passe', async () => {
    const r = await request(ctx.app)
      .patch(`/api/v1/users/${ctx.ref.users.sup}`)
      .set('Authorization', admin)
      .send({ password: 'NouveauMdp-2026' })
    assert.equal(r.status, 200)
    assert.ok(await login(ctx.app, 'sup', 'NouveauMdp-2026'))
  })

  it('404 sur compte inconnu', async () => {
    const r = await request(ctx.app)
      .patch('/api/v1/users/00000000-0000-4000-8000-000000000000')
      .set('Authorization', admin)
      .send({ full_name: 'X' })
    assert.equal(r.status, 404)
    assert.equal(r.body.error.code, 'NOT_FOUND')
  })
})
