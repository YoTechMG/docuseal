/* Builder embedding is not bundled in self-host; open template editor in YoSign. */
(function () {
  class DocusealBuilder extends HTMLElement {
    connectedCallback () {
      const adminUrl = document.querySelector('meta[name="yotech-app-url"]')?.content
      const src = this.getAttribute('data-src') || adminUrl || '/'

      this.innerHTML = `
        <div style="font-family: system-ui, sans-serif; padding: 1.5rem; border: 1px dashed #ccc; border-radius: 12px; text-align: center;">
          <p style="margin: 0 0 0.75rem;">Éditeur de modèle disponible dans YoSign.</p>
          <a href="${src}" target="_blank" rel="noopener" style="color: #291434; font-weight: 600;">Ouvrir le builder</a>
        </div>
      `
    }
  }

  if (!customElements.get('docuseal-builder')) {
    customElements.define('docuseal-builder', DocusealBuilder)
  }
})()