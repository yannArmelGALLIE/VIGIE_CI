import assert from 'node:assert/strict'
import { beforeEach, describe, it } from 'node:test'
import jwt from 'jsonwebtoken'
import request from 'supertest'
import { config } from '../src/config.js'
import { createApp } from '../src/app.js'
import { bearer, keys, login, PASSWORD, setup } from './helpers.js'

let ctx
beforeEach(async () => {
  ctx = await setup()
})

const post = (path, body) => request(ctx.app).post(path).send(body)

describe('POST /auth/login', () => {
  it('retourne le jeton et le profil', async () => {
    const body = await login(ctx.app, 'sup')
    assert.equal(body.token_type, 'bearer')
    assert.equal(body.expires_in, 3600)
    assert.equal(body.user.role, 'supervisor')
    assert.equal(body.user.district_id, ctx.ref.d1)
    assert.equal(body.user.locality_id, null)
    assert.ok(!JSON.stringify(body).includes('password_hash'))
  })

  it('émet un JWT RS256 conforme au contrat', async () => {
    const { access_token: token } = await login(ctx.app, 'asc')
    const decoded = jwt.decode(token, { complete: true })
    assert.equal(decoded.header.alg, 'RS256')
    const c = decoded.payload
    assert.equal(c.iss, 'vigie-ci-auth')
    assert.equal(c.aud, 'vigie-ci-api')
    assert.equal(c.exp - c.iat, 3600)
    assert.equal(c.locality_id, ctx.ref.l1)
    for (const k of ['sub', 'username', 'role', 'district_id', 'locality_id']) assert.ok(k in c, k)
  })

  it('échec générique, compte existant ou non', async () => {
    const r1 = await post('/api/v1/auth/login', { username: 'sup', password: 'mauvais' })
    const r2 = await post('/api/v1/auth/login', { username: 'inconnu', password: 'mauvais' })
    assert.equal(r1.status, 401)
    assert.equal(r2.status, 401)
    assert.deepEqual(r1.body, r2.body)
    assert.equal(r1.body.error.code, 'UNAUTHORIZED')
  })

  it('refuse les champs supplémentaires', async () => {
    const r = await post('/api/v1/auth/login', { username: 'sup', password: 'x', role: 'admin' })
    assert.equal(r.status, 422)
    assert.equal(r.body.error.code, 'VALIDATION_ERROR')
  })

  it('limite les tentatives', async () => {
    for (let i = 0; i < 5; i++) await post('/api/v1/auth/login', { username: 'sup', password: 'faux' })
    const r = await post('/api/v1/auth/login', { username: 'sup', password: PASSWORD })
    assert.equal(r.status, 429)
    assert.equal(r.body.error.code, 'RATE_LIMITED')
  })
})

describe('GET /auth/me', () => {
  it('renvoie le profil courant', async () => {
    const r = await request(ctx.app).get('/api/v1/auth/me').set('Authorization', await bearer(ctx.app, 'asc'))
    assert.equal(r.status, 200)
    assert.equal(r.body.username, 'asc')
  })

  it('401 sans jeton ou avec un jeton corrompu', async () => {
    const r = await request(ctx.app).get('/api/v1/auth/me')
    assert.equal(r.status, 401)
    assert.equal(r.headers['www-authenticate'], 'Bearer')
    const { access_token: t } = await login(ctx.app, 'asc')
    const r2 = await request(ctx.app).get('/api/v1/auth/me').set('Authorization', `Bearer ${t.slice(0, -4)}abcd`)
    assert.equal(r2.status, 401)
  })

  it('refuse un jeton expiré', async () => {
    const now = Math.floor(Date.now() / 1000)
    const token = jwt.sign(
      {
        sub: ctx.ref.users.asc, username: 'asc', role: 'asc', district_id: ctx.ref.d1, locality_id: ctx.ref.l1,
        iss: 'vigie-ci-auth', aud: 'vigie-ci-api', iat: now - 7200, exp: now - 3600,
      },
      keys.privateKey,
      { algorithm: 'RS256' },
    )
    const r = await request(ctx.app).get('/api/v1/auth/me').set('Authorization', `Bearer ${token}`)
    assert.equal(r.status, 401)
  })

  it('refuse un jeton HS256', async () => {
    const now = Math.floor(Date.now() / 1000)
    const token = jwt.sign(
      {
        sub: ctx.ref.users.admin, username: 'admin', role: 'admin', district_id: null, locality_id: null,
        iss: 'vigie-ci-auth', aud: 'vigie-ci-api', iat: now, exp: now + 600,
      },
      'secret-quelconque-suffisamment-long-pour-hs256',
      { algorithm: 'HS256' },
    )
    const r = await request(ctx.app).get('/api/v1/users').set('Authorization', `Bearer ${token}`)
    assert.equal(r.status, 401)
  })

  it('compte désactivé : jeton refusé et connexion impossible', async () => {
    const ascAuth = await bearer(ctx.app, 'asc')
    const r = await request(ctx.app)
      .patch(`/api/v1/users/${ctx.ref.users.asc}`)
      .set('Authorization', await bearer(ctx.app, 'admin'))
      .send({ is_active: false })
    assert.equal(r.status, 200)
    assert.equal((await request(ctx.app).get('/api/v1/auth/me').set('Authorization', ascAuth)).status, 401)
    assert.equal((await post('/api/v1/auth/login', { username: 'asc', password: PASSWORD })).status, 401)
  })

  it('un changement de rattachement invalide le jeton', async () => {
    const ascAuth = await bearer(ctx.app, 'asc')
    const r = await request(ctx.app)
      .patch(`/api/v1/users/${ctx.ref.users.asc}`)
      .set('Authorization', await bearer(ctx.app, 'admin'))
      .send({ locality_id: ctx.ref.l2 })
    assert.equal(r.status, 200, JSON.stringify(r.body))
    assert.equal((await request(ctx.app).get('/api/v1/auth/me').set('Authorization', ascAuth)).status, 401)
  })
})

describe('divers', () => {
  it('autorise le preflight CORS depuis toute origine lorsque configuré avec *', async () => {
    const originalOrigins = config.corsOrigins
    config.corsOrigins = ['*']
    try {
      const app = createApp(ctx.db)
      const response = await request(app)
        .options('/api/v1/auth/login')
        .set('Origin', 'https://any-app.example')
        .set('Access-Control-Request-Method', 'POST')
        .set('Access-Control-Request-Headers', 'authorization,content-type')

      assert.equal(response.status, 204)
      assert.equal(response.headers['access-control-allow-origin'], '*')
      assert.match(response.headers['access-control-allow-methods'], /POST/)
      assert.match(response.headers['access-control-allow-headers'], /Authorization/i)
    } finally {
      config.corsOrigins = originalOrigins
    }
  })

  it('journalise la méthode, la route sans query string et le statut HTTP', async () => {
    const originalInfo = console.info
    const logs = []
    console.info = (message) => logs.push(message)
    try {
      const response = await request(ctx.app)
        .get('/health?check=1')
        .set('User-Agent', 'VIGIE-ASC-Test')

      assert.equal(response.status, 200)
      const entry = JSON.parse(logs[0])
      assert.equal(entry.event, 'http_request')
      assert.equal(entry.method, 'GET')
      assert.equal(entry.path, '/health')
      assert.equal(entry.status, 200)
      assert.equal(entry.user_agent, 'VIGIE-ASC-Test')
      assert.equal(typeof entry.duration_ms, 'number')
      assert.ok(entry.client_ip)
    } finally {
      console.info = originalInfo
    }
  })

  it('/health et 404 normalisé', async () => {
    assert.equal((await request(ctx.app).get('/health')).status, 200)
    const r = await request(ctx.app).get('/api/v1/inexistant')
    assert.equal(r.status, 404)
    assert.equal(r.body.error.code, 'NOT_FOUND')
  })

  it('JSON invalide → 422', async () => {
    const r = await request(ctx.app).post('/api/v1/auth/login').set('Content-Type', 'application/json').send('{oups')
    assert.equal(r.status, 422)
  })
})
