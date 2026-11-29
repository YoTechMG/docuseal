# Devis / contrats ERP → YoSign (PDF + zones)

## Endpoint

```http
POST https://docuseal.yotech.mg/api/submissions/pdf
X-Auth-Token: <jeton d’intégration du compte, généré dans YoSign>
Content-Type: application/json
```

Ne pas utiliser un jeton API personnel (Paramètres → API, premier champ) : il est lié à un utilisateur.

1. Dans YoSign : Paramètres → API → **Jeton d’intégration ERP (compte)** → Générer.
2. Dans l’ERP uniquement : coller ce jeton dans `DOCUSEAL_API_TOKEN`. YoSign le connaît déjà, pas de variable d’environnement YoSign à ajouter.

Les soumissions appartiennent au compte ; n’importe quel commercial peut les envoyer. Le signataire YoTech est l’e-mail de l’utilisateur ERP connecté (`submitters[].email` rôle `YoTech`).

## Corps de requête (résumé)

| Clé | Obligatoire | Description |
|-----|-------------|-------------|
| `documents` | oui | Liste `{ name, file, fields? }` |
| `file` | oui | PDF en **base64** ou **URL HTTPS** téléchargeable par le serveur |
| `documents[].fields` | recommandé | Zones si le PDF n’a pas de widgets AcroForm |
| `submitters` | oui | `{ role, email, phone?, metadata? }` — `role` = même libellé que `fields[].role` |
| `send_email` | non | `false` si embed ERP uniquement (défaut serveur : `true`) |
| `send_sms` | non | `true` si `BEFIANA_SMS_API_KEY` + téléphone signataire |
| `name` | non | Titre de la soumission |
| `order` | non | `preserved` (défaut) ou `random` |
| `completed_redirect_url` | non | URL après signature (dans l’iframe) |

## Coordonnées des champs

Deux formats acceptés :

1. **Relatives (recommandé)** — `x`, `y`, `w`, `h` entre **0 et 1** (fraction de la page), comme dans le builder YoSign.
2. **Pixels** — valeurs > 1,5 : converties automatiquement à partir du size de la page PDF.

`page` : numéro de page à partir de **1** (1 = première page).

Types usuels : `signature`, `initials`, `date`, `text`.

## Exemple minimal (2 signataires)

```json
{
  "name": "Contrat DEV-2025-042",
  "send_email": false,
  "order": "preserved",
  "submitters": [
    {
      "role": "Client",
      "email": "client@acme.mg",
      "metadata": { "erp_quote_id": "42" }
    },
    {
      "role": "YoTech",
      "email": "commercial@yotech.mg"
    }
  ],
  "documents": [
    {
      "name": "Contrat",
      "file": "<base64 PDF>",
      "fields": [
        {
          "name": "Signature Client",
          "type": "signature",
          "role": "Client",
          "required": true,
          "areas": [{ "x": 0.12, "y": 0.82, "w": 0.28, "h": 0.06, "page": 1 }]
        },
        {
          "name": "Signature YoTech",
          "type": "signature",
          "role": "YoTech",
          "areas": [{ "x": 0.55, "y": 0.82, "w": 0.28, "h": 0.06, "page": 1 }]
        }
      ]
    }
  ]
}
```

## Réponse

Tableau de submitters (même format que `POST /api/submissions`), avec **`embed_src`** par signataire :

```text
https://docuseal.yotech.mg/s/<slug>
```

## Côté ERP React — flux

1. **Backend** génère le PDF (React PDF, Puppeteer, etc.) — contenu unique, conditions variables.
2. **Backend** calcule les rectangles de signature (même repère que le PDF exporté).
3. **Backend** appelle `POST /api/submissions/pdf`.
4. **Frontend** affiche `<docuseal-form data-src="{{ embed_src du signataire courant }}">` (voir [yotech-embedding-erp.md](yotech-embedding-erp.md)).
5. **Webhook** `submission.completed` ou événement `completed` sur le composant → mise à jour du statut devis/contrat.
6. PDF signé : `GET /api/submissions/:id/documents`.

## Infra YoSign

- `EMBED_ALLOWED_ORIGINS=https://erp.yotech.mg` (iframe).
- Jeton API sur le service ERP uniquement.
- Option SMS : `send_sms: true` + numéro `+261…`.

## PDF sans `fields` dans le JSON

Si le PDF contient déjà des **champs formulaire AcroForm** (signature, texte), YoSign peut les détecter à l’import. Pour des contrats 100 % dessinés depuis React, fournir **`fields` avec zones** est la méthode fiable.

## Calibrage des zones depuis React

- Exporter un PDF de référence et ouvrir le template une fois dans YoSign pour lire les `x/y/w/h` du builder, **ou**
- Utiliser les dimensions de page du générateur PDF (souvent 595×842 pt) :  
  `x_rel = x_pt / pageWidth`, etc.