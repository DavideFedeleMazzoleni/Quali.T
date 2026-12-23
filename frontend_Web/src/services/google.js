/*
 * Accesso con Google tramite Google Identity Services (GIS).
 *
 * Richiede un OAuth Client ID di tipo "Web application" in
 * VITE_GOOGLE_CLIENT_ID (vedi .env.example), con l'origine del sito tra le
 * "Authorized JavaScript origins".
 *
 * IMPORTANTE: il token (JWT) viene letto solo per precompilare nome ed e-mail.
 * Non è una prova di autenticazione finché non lo verifica il backend
 * (https://developers.google.com/identity/gsi/web/guides/verify-google-id-token).
 */

const CLIENT_ID = import.meta.env.VITE_GOOGLE_CLIENT_ID || ''
const SCRIPT_SRC = 'https://accounts.google.com/gsi/client'

export const googleConfigured = Boolean(CLIENT_ID)

let scriptPromise = null

export function loadGoogleScript() {
  if (window.google?.accounts?.id) return Promise.resolve(window.google)
  if (scriptPromise) return scriptPromise

  scriptPromise = new Promise((resolve, reject) => {
    const script = document.createElement('script')
    script.src = SCRIPT_SRC
    script.async = true
    script.defer = true
    script.onload = () => resolve(window.google)
    script.onerror = () => {
      scriptPromise = null
      reject(new Error('google-script'))
    }
    document.head.appendChild(script)
  })

  return scriptPromise
}

export function decodeCredential(credential) {
  const payload = credential.split('.')[1]
  if (!payload) throw new Error('invalid-credential')

  const base64 = payload.replace(/-/g, '+').replace(/_/g, '/')
  const binary = atob(base64.padEnd(Math.ceil(base64.length / 4) * 4, '='))
  const json = decodeURIComponent(
    Array.from(binary, (char) => `%${char.charCodeAt(0).toString(16).padStart(2, '0')}`).join(''),
  )
  const data = JSON.parse(json)

  return {
    sub: data.sub,
    email: data.email,
    emailVerified: data.email_verified !== false,
    name: data.name || [data.given_name, data.family_name].filter(Boolean).join(' '),
    picture: data.picture || '',
    credential,
  }
}

export async function renderGoogleButton(element, { text, locale, width, onIdentity, onError }) {
  const google = await loadGoogleScript()

  google.accounts.id.initialize({
    client_id: CLIENT_ID,
    ux_mode: 'popup',
    callback: ({ credential }) => {
      try {
        onIdentity(decodeCredential(credential))
      } catch (error) {
        onError?.(error)
      }
    },
  })

  element.innerHTML = ''
  google.accounts.id.renderButton(element, {
    type: 'standard',
    theme: 'outline',
    size: 'large',
    shape: 'pill',
    logo_alignment: 'left',
    text,
    locale,
    width,
  })
}
