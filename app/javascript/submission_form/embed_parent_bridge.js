const EMBED_QUERY = () => new URLSearchParams(window.location.search).get('embed') === '1'

export function embedContextActive () {
  if (typeof window === 'undefined') return false
  return EMBED_QUERY() || window.self !== window.top
}

export function postMessageToEmbedParent (eventName, detail = {}) {
  if (!embedContextActive() || window.self === window.top) return

  const referrer = document.referrer
  let targetOrigin = '*'

  if (referrer) {
    try {
      targetOrigin = new URL(referrer).origin
    } catch (_e) {
      targetOrigin = '*'
    }
  }

  window.parent.postMessage(
    { type: `docuseal:${eventName}`, detail },
    targetOrigin
  )
}