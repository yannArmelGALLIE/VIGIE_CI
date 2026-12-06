/**
 * Adresses des services :
 *  - Service 1, Auth         : déployé sur Render
 *  - Service 2, Surveillance : déployé sur Render
 * Intégrées dans l'APK au moment du build. Surcharge possible dans mobile/.env :
 * EXPO_PUBLIC_AUTH_URL, EXPO_PUBLIC_SURVEILLANCE_URL.
 */
export const AUTH_URL = (process.env.EXPO_PUBLIC_AUTH_URL ?? 'https://vigie-ci.onrender.com').replace(/\/$/, '')
export const SURVEILLANCE_URL = (process.env.EXPO_PUBLIC_SURVEILLANCE_URL ?? 'https://vigie-ci-1.onrender.com').replace(/\/$/, '')
