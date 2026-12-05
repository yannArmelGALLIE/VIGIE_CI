// Format d'erreur normalisé (API_CONTRACT.md §9) :
// {"error": {"code": "...", "message": "...", "details": [{"field": "...", "message": "..."}]}}

export const CODES = {
  400: ['BUSINESS_RULE_VIOLATION', 'Règle métier non respectée.'],
  401: ['UNAUTHORIZED', 'Authentification requise.'],
  403: ['FORBIDDEN', 'Permissions insuffisantes.'],
  404: ['NOT_FOUND', 'Ressource introuvable.'],
  409: ['CONFLICT', "Conflit avec l'état actuel."],
  422: ['VALIDATION_ERROR', 'Données invalides.'],
  429: ['RATE_LIMITED', 'Trop de tentatives, réessayez plus tard.'],
  500: ['INTERNAL_ERROR', 'Erreur interne.'],
  503: ['SERVICE_UNAVAILABLE', 'Service indisponible.'],
}

export class ApiError extends Error {
  constructor(status, message, details = []) {
    const [code, fallback] = CODES[status] ?? CODES[500]
    super(message ?? fallback)
    this.status = status
    this.code = code
    this.details = details
  }
}

export const unauthorized = (message) => new ApiError(401, message)
export const forbidden = (message) => new ApiError(403, message)
export const notFound = () => new ApiError(404)

/** Erreur 400 portant sur un champ. */
export function violation(field, message) {
  return new ApiError(400, message, [{ field, message }])
}

export function sendError(res, status, code, message, details = []) {
  if (status === 401) res.set('WWW-Authenticate', 'Bearer')
  res.status(status).json({ error: { code, message, details } })
}

export function notFoundHandler(_req, res) {
  sendError(res, 404, 'NOT_FOUND', 'Ressource introuvable.')
}

// eslint-disable-next-line no-unused-vars
export function errorHandler(err, _req, res, _next) {
  if (err instanceof ApiError) return sendError(res, err.status, err.code, err.message, err.details)
  // JSON mal formé ou corps trop volumineux (express.json)
  if (err?.type === 'entity.parse.failed') return sendError(res, 422, 'VALIDATION_ERROR', 'Corps JSON invalide.')
  if (err?.type === 'entity.too.large') return sendError(res, 422, 'VALIDATION_ERROR', 'Corps de requête trop volumineux.')
  // Jamais de stack trace ni de secret dans la réponse ou les journaux.
  console.error(`[auth] erreur interne : ${err?.name ?? 'Error'}${err?.code ? ` (${err.code})` : ''}`)
  return sendError(res, 500, 'INTERNAL_ERROR', 'Erreur interne.')
}
