# Intégration embedding YoSign ↔ ERP YoTech

## 1. Configuration infra (Dokploy)

```env
EMBED_ALLOWED_ORIGINS=https://erp.yotech.mg https://staging-erp.yotech.mg
APP_URL=https://docuseal.yotech.mg
```

Redéployer le stack après modification. Sans cette variable, les pages `/s/…` et `/d/…` ne peuvent pas être affichées dans une iframe sur un autre domaine.

## 2. Flux recommandé (contrat / devis)

1. **ERP** appelle l’API YoSign : `POST /api/submissions/pdf` avec le **PDF généré** et les **zones** (voir [yotech-erp-pdf-contracts.md](yotech-erp-pdf-contracts.md)), ou `POST /api/submissions` avec un `template_id` fixe.
2. Récupérer dans la réponse `submitters[].embed_src` → URL du type `https://docuseal.yotech.mg/s/{slug}`.
3. **Page ERP** charge le snippet d’embed et pointe `data-src` vers cette URL.

```html
<script src="https://docuseal.yotech.mg/js/form.js"></script>
<docuseal-form
  id="docusealForm"
  data-src="https://docuseal.yotech.mg/s/SLUG_SIGNATAIRE"
></docuseal-form>
<script>
  document.getElementById('docusealForm').addEventListener('completed', (e) => {
    console.log('Signature terminée', e.detail)
    // Mettre à jour le statut du devis/contrat dans l’ERP
  })
</script>
```

## 3. Événements

| Événement | Quand |
|-----------|--------|
| `init` | Composant monté |
| `load` | Iframe chargée |
| `completed` | Signataire a terminé (détail : slug, submitter, réponse API) |

## 4. Alternatives

- **Nouvelle fenêtre** : ouvrir `embed_src` sans iframe (aucune config `EMBED_ALLOWED_ORIGINS` requise).
- **Webhooks** : `submission.completed` pour synchroniser l’ERP sans rester sur la page embed.

## 5. Builder de modèles

`<docuseal-builder>` affiche un lien vers l’admin YoSign. La création / édition de modèles reste dans l’interface YoSign ou via l’API templates.