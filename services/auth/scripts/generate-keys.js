// Génère une paire de clés RSA de démonstration pour signer les JWT (RS256).
// Usage : npm run keys [-- --force]
//
// - keys/jwt_private.pem : reste dans le service Auth (jamais commitée).
// - keys/jwt_public.pem  : à fournir au service Surveillance (JWT_PUBLIC_KEY_PATH).
import { generateKeyPairSync } from 'node:crypto'
import { existsSync, mkdirSync, writeFileSync } from 'node:fs'
import path from 'node:path'
import { config } from '../src/config.js'

const { privateKeyPath, publicKeyPath } = config.jwt

if (existsSync(privateKeyPath) && !process.argv.includes('--force')) {
  console.log(`Clé déjà présente : ${privateKeyPath} (ajoutez --force pour la remplacer)`)
} else {
  const { privateKey, publicKey } = generateKeyPairSync('rsa', {
    modulusLength: 2048,
    publicKeyEncoding: { type: 'spki', format: 'pem' },
    privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
  })
  for (const p of [privateKeyPath, publicKeyPath]) mkdirSync(path.dirname(p), { recursive: true })
  writeFileSync(privateKeyPath, privateKey, { mode: 0o600 })
  writeFileSync(publicKeyPath, publicKey)
  console.log(`Clé privée  : ${privateKeyPath}\nClé publique : ${publicKeyPath}`)
}
