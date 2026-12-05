// Schémas d'entrée stricts : tout champ non prévu est refusé (422).
import { z } from 'zod'
import { ApiError } from './errors.js'
import { ROLES } from './security.js'

z.config(z.locales.fr())

const name150 = z.string().trim().min(1).max(150)
const uuid = z.uuid()
const role = z.enum(ROLES)
const username = z.string().trim().regex(/^[A-Za-z0-9._-]{3,100}$/, '3 à 100 caractères : lettres, chiffres, . _ -')
const password = z.string().min(8).max(128)
const syndromeCode = z.string().trim().regex(/^[a-z0-9_]{2,50}$/, 'minuscules, chiffres et « _ » (2 à 50)')
const latitude = z.number().min(-90).max(90).nullable()
const longitude = z.number().min(-180).max(180).nullable()
const queryBool = z.enum(['true', 'false']).transform((v) => v === 'true')

export const schemas = {
  login: z.strictObject({ username: z.string().min(1).max(100), password: z.string().min(1).max(128) }),

  userCreate: z.strictObject({
    username,
    full_name: name150,
    password,
    role,
    district_id: uuid.nullable().optional(),
    locality_id: uuid.nullable().optional(),
    is_active: z.boolean().optional(),
  }),
  userUpdate: z.strictObject({
    username: username.optional(),
    full_name: name150.optional(),
    password: password.optional(),
    role: role.optional(),
    district_id: uuid.nullable().optional(),
    locality_id: uuid.nullable().optional(),
    is_active: z.boolean().optional(),
  }),
  userQuery: z.object({
    page: z.coerce.number().int().min(1).default(1),
    page_size: z.coerce.number().int().min(1).max(100).default(20),
    role: role.optional(),
    district_id: uuid.optional(),
    is_active: queryBool.optional(),
    q: z.string().trim().max(100).optional(),
  }),

  districtCreate: z.strictObject({ name: name150, is_active: z.boolean().optional() }),
  districtUpdate: z.strictObject({ name: name150.optional(), is_active: z.boolean().optional() }),

  localityCreate: z.strictObject({
    district_id: uuid,
    name: name150,
    latitude: latitude.optional(),
    longitude: longitude.optional(),
    is_active: z.boolean().optional(),
  }),
  localityUpdate: z.strictObject({
    district_id: uuid.optional(),
    name: name150.optional(),
    latitude: latitude.optional(),
    longitude: longitude.optional(),
    is_active: z.boolean().optional(),
  }),

  syndromeCreate: z.strictObject({
    code: syndromeCode,
    name: name150,
    description: z.string().trim().max(2000).nullable().optional(),
    is_active: z.boolean().optional(),
  }),
  syndromeUpdate: z.strictObject({
    code: syndromeCode.optional(),
    name: name150.optional(),
    description: z.string().trim().max(2000).nullable().optional(),
    is_active: z.boolean().optional(),
  }),

  referentialQuery: z.object({
    include_inactive: queryBool.default(false),
    district_id: uuid.optional(),
  }),
  idParam: z.object({ id: uuid }),
}

/** Valide `data` ou lève une 422 au format du contrat. */
export function parse(schema, data) {
  const result = schema.safeParse(data ?? {})
  if (result.success) return result.data
  const details = result.error.issues.map((issue) => ({
    field: issue.path.length ? issue.path.join('.') : (issue.keys?.join(', ') ?? null),
    message: issue.message,
  }))
  throw new ApiError(422, 'Données invalides.', details)
}

/** Identifiant de route : un UUID mal formé est traité comme introuvable. */
export function parseId(params) {
  const result = schemas.idParam.safeParse(params)
  if (!result.success) throw new ApiError(404)
  return result.data.id
}
