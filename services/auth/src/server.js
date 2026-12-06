import { createApp } from './app.js'
import { config } from './config.js'
import { createPool } from './db.js'

const pool = createPool()
const app = createApp(pool)

pool.on('error', (err) => {
  console.error(`[auth] erreur PostgreSQL inattendue (${err.code ?? err.name}) : ${err.message}`)
})

const server = app.listen(config.port, () => {
  console.log(`[auth] ${config.appName} à l'écoute sur http://localhost:${config.port} (env : ${config.appEnv})`)
})

pool
  .query('SELECT current_database() AS database, current_user AS role')
  .then(({ rows: [connection] }) => {
    console.info(`[auth] PostgreSQL connecté : base ${connection.database}, rôle ${connection.role}`)
  })
  .catch((err) => {
    console.error(`[auth] PostgreSQL non connecté (${err.code ?? err.name}) : ${err.message}`)
  })

function shutdown() {
  server.close(() => pool.end().finally(() => process.exit(0)))
}
process.on('SIGINT', shutdown)
process.on('SIGTERM', shutdown)
