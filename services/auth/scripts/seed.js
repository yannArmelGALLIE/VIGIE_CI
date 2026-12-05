// Référentiels et comptes fictifs de démonstration (relançable).
// Usage (après `npm run migrate`) : npm run seed
//
// - UUID déterministes (UUID v5) : les autres services retrouvent les mêmes identifiants.
// - N'écrase jamais une entrée existante, ne supprime rien.
// - Mot de passe des comptes de démo : SEED_DEMO_PASSWORD, sinon la valeur par défaut
//   ci-dessous (fictive, à ne jamais réutiliser ailleurs).
import { createHash } from 'node:crypto'
import { pathToFileURL } from 'node:url'
import '../src/config.js'
import { createPool } from '../src/db.js'
import { hashPassword } from '../src/security.js'

export const DEFAULT_PASSWORD = 'VigieDemo2026!'
const NAMESPACE = '6f1c2a4e-9d3b-4c55-8a10-7e2b9c0d1f00'

/** UUID v5 (RFC 9562) : identifiant stable dérivé d'un nom. */
export function uuidv5(name, namespace = NAMESPACE) {
  const ns = Buffer.from(namespace.replace(/-/g, ''), 'hex')
  const hash = createHash('sha1').update(Buffer.concat([ns, Buffer.from(name, 'utf8')])).digest()
  hash[6] = (hash[6] & 0x0f) | 0x50
  hash[8] = (hash[8] & 0x3f) | 0x80
  const hex = hash.subarray(0, 16).toString('hex')
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`
}

export const ids = {
  district: (name) => uuidv5(`district:${name}`),
  locality: (district, name) => uuidv5(`locality:${district}/${name}`),
  syndrome: (code) => uuidv5(`syndrome:${code}`),
  user: (username) => uuidv5(`user:${username}`),
}

export const DISTRICTS = {
  'Bouaké Nord-Ouest': [
    'Air France', 'Ahougnansou', 'Belleville', 'Broukro', 'Dar-Es-Salam',
    'Kennedy', 'Koko', 'Nimbo', 'Sokoura',
  ],
  Korhogo: ['Korhogo Centre', 'Petit Paris'],
}

// Coordonnées APPROXIMATIVES (démonstration de la carte P-B5), à vérifier avant usage réel.
export const COORDS = {
  'Air France': [7.7005, -5.0405],
  Ahougnansou: [7.6735, -5.0195],
  Belleville: [7.7055, -5.0215],
  Broukro: [7.6880, -5.0560],
  'Dar-Es-Salam': [7.7210, -5.0330],
  Kennedy: [7.6950, -5.0085],
  Koko: [7.6840, -5.0350],
  Nimbo: [7.6655, -5.0420],
  Sokoura: [7.7120, -5.0495],
  'Korhogo Centre': [9.4580, -5.6295],
  'Petit Paris': [9.4650, -5.6180],
}

export const SYNDROMES = [
  ['fever_rash', 'Fièvre avec éruption', "Fièvre accompagnée d'une éruption cutanée."],
  ['fever_cough', 'Fièvre et toux', 'Fièvre accompagnée de toux.'],
  ['acute_diarrhea', 'Diarrhée aiguë', "Selles liquides fréquentes d'apparition récente."],
  ['fever_only', 'Fièvre seule', 'Fièvre sans autre signe associé déclaré.'],
]

// [username, full_name, role, district, locality]
export const USERS = [
  ['admin_demo', 'Administrateur Démo', 'admin', null, null],
  ['supervisor_demo', 'Superviseur Démo Bouaké', 'supervisor', 'Bouaké Nord-Ouest', null],
  ['asc_demo', 'ASC Démo Koko', 'asc', 'Bouaké Nord-Ouest', 'Koko'],
  ['asc_demo2', 'ASC Démo Belleville', 'asc', 'Bouaké Nord-Ouest', 'Belleville'],
  ['supervisor_korhogo_demo', 'Superviseur Démo Korhogo', 'supervisor', 'Korhogo', null],
]

async function insertIfMissing(db, sql, params) {
  const { rowCount } = await db.query(`${sql} ON CONFLICT DO NOTHING`, params)
  return rowCount ?? 0
}

export async function seed(db, { password = process.env.SEED_DEMO_PASSWORD || DEFAULT_PASSWORD, log = console.log } = {}) {
  let created = 0
  for (const [district, localities] of Object.entries(DISTRICTS)) {
    created += await insertIfMissing(db, 'INSERT INTO identity.districts (id, name) VALUES ($1, $2)', [
      ids.district(district),
      district,
    ])
    for (const locality of localities) {
      const [lat, lon] = COORDS[locality] ?? [null, null]
      created += await insertIfMissing(
        db,
        'INSERT INTO identity.localities (id, district_id, name, latitude, longitude) VALUES ($1, $2, $3, $4, $5)',
        [ids.locality(district, locality), ids.district(district), locality, lat, lon],
      )
      // Localités créées par une version précédente du seed : coordonnées ajoutées si absentes.
      await db.query(
        'UPDATE identity.localities SET latitude = $2, longitude = $3 WHERE id = $1 AND latitude IS NULL',
        [ids.locality(district, locality), lat, lon],
      )
    }
  }
  for (const [code, name, description] of SYNDROMES) {
    created += await insertIfMissing(
      db,
      'INSERT INTO identity.syndromes (id, code, name, description) VALUES ($1, $2, $3, $4)',
      [ids.syndrome(code), code, name, description],
    )
  }
  const hash = await hashPassword(password)
  for (const [username, fullName, role, district, locality] of USERS) {
    const n = await insertIfMissing(
      db,
      `INSERT INTO identity.users (id, username, full_name, password_hash, role, district_id, locality_id)
       VALUES ($1, $2, $3, $4, $5, $6, $7)`,
      [
        ids.user(username),
        username,
        fullName,
        hash,
        role,
        district ? ids.district(district) : null,
        locality ? ids.locality(district, locality) : null,
      ],
    )
    if (n) log(`  + ${role.padEnd(10)} ${username}`)
    created += n
  }
  return created
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const pool = createPool()
  try {
    const created = await seed(pool)
    console.log(`Seed terminé : ${created} entrée(s) créée(s).`)
    if (!process.env.SEED_DEMO_PASSWORD) console.log(`Mot de passe des comptes de démo : ${DEFAULT_PASSWORD}`)
  } catch (err) {
    console.error(`Seed échoué : ${err.message}`)
    process.exitCode = 1
  } finally {
    await pool.end()
  }
}
