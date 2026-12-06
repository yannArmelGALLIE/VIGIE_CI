import cors from 'cors'
import express from 'express'
import { config } from './config.js'
import { errorHandler, notFoundHandler } from './errors.js'
import { router as authRouter } from './routes/auth.js'
import { router as referentialsRouter } from './routes/referentials.js'
import { router as usersRouter } from './routes/users.js'

/** Crée l'application Express. `db` expose `query(sql, params)` (pg.Pool). */
export function createApp(db) {
  const app = express()
  app.locals.db = db
  app.disable('x-powered-by')
  app.set('trust proxy', config.appEnv === 'production' ? 1 : false)

  app.use((req, res, next) => {
    const startedAt = process.hrtime.bigint()
    res.on('finish', () => {
      console.info(JSON.stringify({
        event: 'http_request',
        method: req.method,
        path: req.originalUrl.split('?')[0],
        status: res.statusCode,
        duration_ms: Number(process.hrtime.bigint() - startedAt) / 1e6,
        client_ip: req.ip,
        user_agent: req.get('user-agent')?.slice(0, 256) ?? null,
      }))
    })
    next()
  })

  app.use(
    cors({
      origin: config.corsOrigins.includes('*') ? '*' : config.corsOrigins,
      credentials: false, // jeton Bearer dans l'en-tête, pas de cookie
      methods: ['GET', 'POST', 'PATCH', 'PUT', 'OPTIONS'],
      allowedHeaders: ['Authorization', 'Content-Type'],
    }),
  )
  app.use(express.json({ limit: '100kb' }))

  app.get('/health', async (_req, res) => {
    try {
      await db.query('SELECT 1')
      res.json({ status: 'ok', service: 'auth' })
    } catch {
      res.status(503).json({ status: 'unavailable', service: 'auth' })
    }
  })

  const api = express.Router()
  api.use(authRouter, usersRouter, referentialsRouter)
  app.use('/api/v1', api)

  app.use(notFoundHandler)
  app.use(errorHandler)
  return app
}
