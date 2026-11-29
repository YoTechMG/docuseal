/* YoTech self-hosted embedding — compatible with <docuseal-form> (DocuSeal embedded API). */
(function () {
  const QUERY_ATTRS = {
    email: 'email',
    name: 'name',
    'role': 'role',
    language: 'lang',
    preview: 'preview',
    expand: 'expand',
    minimize: 'minimize',
    logo: 'logo',
    token: 'token',
    'completed-redirect-url': 'completed_redirect_url'
  }

  function boolAttr (element, name, defaultValue) {
    if (!element.hasAttribute(`data-${name}`)) return defaultValue
    const raw = element.getAttribute(`data-${name}`)
    return raw !== 'false' && raw !== '0'
  }

  function buildIframeSrc (element) {
    const rawSrc = element.getAttribute('data-src')
    if (!rawSrc) {
      throw new Error('docuseal-form: data-src is required')
    }

    const url = new URL(rawSrc, window.location.href)
    url.searchParams.set('embed', '1')

    Object.entries(QUERY_ATTRS).forEach(([dataKey, param]) => {
      const value = element.getAttribute(`data-${dataKey}`)
      if (value != null && value !== '') {
        url.searchParams.set(param, value)
      }
    })

    return url.toString()
  }

  function expectedOrigin (element) {
    try {
      return new URL(element.getAttribute('data-src'), window.location.href).origin
    } catch (_e) {
      return null
    }
  }

  class DocusealForm extends HTMLElement {
    connectedCallback () {
      if (this._mounted) return
      this._mounted = true

      this.style.display = 'block'
      this.style.minHeight = '640px'

      const iframe = document.createElement('iframe')
      const src = buildIframeSrc(this)
      const origin = expectedOrigin(this)

      iframe.src = src
      iframe.setAttribute('title', 'YoSign — formulaire de signature')
      iframe.setAttribute('allow', 'clipboard-write')
      iframe.style.width = '100%'
      iframe.style.height = '100%'
      iframe.style.minHeight = '640px'
      iframe.style.border = '0'
      iframe.style.borderRadius = boolAttr(this, 'expand', true) ? '12px' : '8px'

      this._iframe = iframe
      this.appendChild(iframe)

      iframe.addEventListener('load', () => {
        this.dispatchEvent(new CustomEvent('load', { bubbles: true, detail: { src } }))
      })

      this._onMessage = (event) => {
        if (origin && event.origin !== origin) return
        const payload = event.data
        if (!payload || typeof payload.type !== 'string' || !payload.type.startsWith('docuseal:')) return

        const name = payload.type.replace('docuseal:', '')
        this.dispatchEvent(new CustomEvent(name, { bubbles: true, detail: payload.detail }))
      }

      window.addEventListener('message', this._onMessage)

      this.dispatchEvent(new CustomEvent('init', { bubbles: true }))
      window.docusealForm = this
    }

    disconnectedCallback () {
      if (this._onMessage) {
        window.removeEventListener('message', this._onMessage)
      }
      if (window.docusealForm === this) {
        delete window.docusealForm
      }
    }
  }

  if (!customElements.get('docuseal-form')) {
    customElements.define('docuseal-form', DocusealForm)
  }
})()