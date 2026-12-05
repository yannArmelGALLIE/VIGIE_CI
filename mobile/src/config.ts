/**
 * Adresses des services (réseau local de l'équipe) :
 *  - Service 1, Auth         : poste 10.17.214.22, port 8001
 *  - Service 2, Surveillance : poste 10.17.214.152, port 8002
 * Intégrées dans l'APK au moment du build. Surcharge possible dans mobile/.env :
 * EXPO_PUBLIC_AUTH_URL, EXPO_PUBLIC_SURVEILLANCE_URL.
 */
export const AUTH_URL = (process.env.EXPO_PUBLIC_AUTH_URL ?? 'http://10.17.214.22:8001').replace(/\/$/, '')
export const SURVEILLANCE_URL = (process.env.EXPO_PUBLIC_SURVEILLANCE_URL ?? 'http://10.17.214.152:8002').replace(/\/$/, '')
