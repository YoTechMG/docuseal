<h1 align="center" style="border-bottom: none">
  <div>
    <a href="https://www.docuseal.com">
      <img  alt="DocuSeal" src="https://github.com/user-attachments/assets/38b45682-ffa4-4919-abde-d2d422325c44" width="80" />
      <br>
    </a>
    DocuSeal
  </div>
</h1>
<h3 align="center">
  Open source document filling and signing
</h3>
<p align="center">
  <a href="https://hub.docker.com/r/docuseal/docuseal">
    <img alt="Docker releases" src="https://img.shields.io/docker/v/docuseal/docuseal">
  </a>
  <a href="https://discord.gg/qygYCDGck9">
    <img src="https://img.shields.io/discord/1125112641170448454?logo=discord"/>
  </a>
  <a href="https://twitter.com/intent/follow?screen_name=docusealco">
    <img src="https://img.shields.io/twitter/follow/docusealco?style=social" alt="Follow @docusealco" />
  </a>
</p>
<p>
DocuSeal is an open source platform that provides secure and efficient digital document signing and processing. Create PDF forms to have them filled and signed online on any device with an easy-to-use, mobile-optimized web tool.
</p>
<h2 align="center">
  <a href="https://demo.docuseal.tech">✨ Live Demo</a>
  <span>|</span>
  <a href="https://docuseal.com/sign_up">☁️ Try in Cloud</a>
</h2>

[![Demo](https://github.com/user-attachments/assets/8344a341-96cf-4df3-aaae-5458a21a65b3)](https://demo.docuseal.tech)

## Features
- PDF form fields builder (WYSIWYG)
- 12 field types available (Signature, Date, File, Checkbox etc.)
- Multiple submitters per document
- Automated emails via SMTP
- Files storage on disk or AWS S3, Google Storage, Azure Cloud
- Automatic PDF eSignature
- PDF signature verification
- User management
- Mobile-optimized signing
- 7 UI languages with signing available in 14 languages
- API and Webhooks for integrations
- Easy to deploy in minutes
- Mobile apps for [iOS](https://apps.apple.com/us/app/docuseal-e-signature/id6823564236) and [Android](https://play.google.com/store/apps/details?id=com.docuseal.app)

## Pro Features
- Company logo and white-label
- User roles
- Automated reminders
- Invitation and identity verification via SMS
- Conditional fields and formulas
- Bulk send with CSV, XLSX spreadsheet import
- SSO / SAML
- Template creation with HTML API ([Guide](https://www.docuseal.com/guides/create-pdf-document-fillable-form-with-html-api))
- Template creation with PDF or DOCX and field tags API ([Guide](https://www.docuseal.com/guides/use-embedded-text-field-tags-in-the-pdf-to-create-a-fillable-form))
- Embedded signing form ([React](https://github.com/docusealco/docuseal-react), [Vue](https://github.com/docusealco/docuseal-vue), [Angular](https://github.com/docusealco/docuseal-angular) or [JavaScript](https://www.docuseal.com/docs/embedded))
- Embedded document form builder ([React](https://github.com/docusealco/docuseal-react), [Vue](https://github.com/docusealco/docuseal-vue), [Angular](https://github.com/docusealco/docuseal-angular) or [JavaScript](https://www.docuseal.com/docs/embedded))
- [Learn more](https://www.docuseal.com/pricing)

## Deploy

|Heroku|Railway|
|:--:|:---:|
| [<img alt="Deploy on Heroku" src="https://www.herokucdn.com/deploy/button.svg" height="40">](https://heroku.com/deploy?template=https://github.com/docusealco/docuseal-heroku) | [<img alt="Deploy on Railway" src="https://railway.app/button.svg" height="40">](https://railway.com/deploy/IGoDnc?referralCode=ruU7JR)|
|**DigitalOcean**|**Render**|
| [<img alt="Deploy on DigitalOcean" src="https://www.deploytodo.com/do-btn-blue.svg" height="40">](https://cloud.digitalocean.com/apps/new?repo=https://github.com/docusealco/docuseal-digitalocean/tree/master&refcode=421d50f53990) | [<img alt="Deploy to Render" src="https://render.com/images/deploy-to-render-button.svg" height="40">](https://render.com/deploy?repo=https://github.com/docusealco/docuseal-render)

#### Docker

```sh
docker run --name docuseal -p 3000:3000 -v.:/data docuseal/docuseal
```

By default DocuSeal docker container uses an SQLite database to store data and configurations. Alternatively, it is possible to use PostgreSQL or MySQL databases by specifying the `DATABASE_URL` env variable.

#### Docker Compose

[![Build Docker image](https://github.com/YoTechMG/docuseal/actions/workflows/docker.yml/badge.svg)](https://github.com/YoTechMG/docuseal/actions/workflows/docker.yml)

Download the compose file into your private server:
```sh
curl https://raw.githubusercontent.com/YoTechMG/docuseal/master/docker-compose.yml > docker-compose.yml
```

The Docker image is built by GitHub Actions (`.github/workflows/docker.yml`)
and published to the GitHub Container Registry:

- `ghcr.io/yotechmg/docuseal:sha-<commit>` — immutable, recommended for production
- `ghcr.io/yotechmg/docuseal:latest` — latest build from `master`
- `ghcr.io/yotechmg/docuseal:<version>` — release tags

Pin the image in the server `.env`:

```env
DOCUSEAL_IMAGE=ghcr.io/yotechmg/docuseal:sha-abc1234
```

Run the app with docker compose. The compose file only exposes the app port; use
your existing reverse proxy (Nginx, Traefik, Cloudflare Tunnel, etc.) for HTTPS:

```sh
docker compose pull app
docker compose up -d
```

If the GHCR package is private, log in to the registry on the server first:

```sh
echo "$GHCR_TOKEN" | docker login ghcr.io -u <github-user> --password-stdin
```

The compose file expects an existing database: set `DATABASE_URL` to your
PostgreSQL or MySQL connection string. The bundled PostgreSQL service has been
removed.

The compose file also runs a Redis service for Sidekiq (background jobs,
webhooks, emails). The app uses `redis://redis:6379/0` by default; set
`REDIS_URL` in `.env` to use an external Redis instead.

```env
REDIS_URL=redis://redis:6379/0
```

### Persistence and encryption keys

The `app` service stores uploaded files (signatures, initials, documents) and
`docuseal.env` in `/data/docuseal`, mounted as the named volume
`docuseal_data`. Keep this volume: it is what makes uploads survive image
rebuilds.

If you previously used the old `./docuseal` bind mount, copy its content into
the named volume **before** the first deploy with this compose file. Otherwise
signatures and attachments will appear missing (the database rows remain, the
files do not):

```sh
docker volume create <project>_docuseal_data
docker run --rm \
  -v "$PWD/docuseal":/from \
  -v <project>_docuseal_data:/to \
  alpine sh -c 'cp -a /from/. /to/'
```

`SECRET_KEY_BASE` is required, and `ENCRYPTION_SECRET` is optional but takes
precedence when set. They derive the Active Record encryption keys: once data
has been written, changing either value makes existing `EncryptedConfig` rows
undecryptable. Set fixed values and never regenerate them.

- If the existing database was encrypted with `SECRET_KEY_BASE` only, leave
  `ENCRYPTION_SECRET` empty.
- Do not introduce a new `ENCRYPTION_SECRET` on an existing database. If you
  must, set it to the SHA-256 of the old `SECRET_KEY_BASE`:
  `printf %s "$SECRET_KEY_BASE" | sha256sum`.
- If the previous key was auto-generated in `./docuseal/docuseal.env`, restore
  that `SECRET_KEY_BASE` value and keep `ENCRYPTION_SECRET` empty.

If encrypted rows were written with an unknown key, repair the affected rows
once the keys are fixed:

```sh
docker compose exec app bin/rails yotech:repair_encrypted_configs
```

## YoTech Casdoor authentication

This deployment authenticates users exclusively with the YoTech Casdoor
instance (the same OAuth application as the YoTech ERP). As soon as Casdoor is
configured, password sign-in, password reset, local 2FA and the first-run setup
form are disabled. Casdoor is the only authentication system.

| Variable | Required | Description |
| --- | --- | --- |
| `CASDOOR_ENABLED` | no | Set to `true` to force Casdoor-only authentication even if the URL is missing |
| `CASDOOR_URL` | yes | Casdoor base URL, e.g. `https://casdoor.yotech.mg`. Setting it enables Casdoor-only authentication |
| `CASDOOR_CLIENT_ID` | yes | OAuth client ID |
| `CASDOOR_CLIENT_SECRET` | yes | OAuth client secret (server side only) |
| `CASDOOR_REDIRECT_URI` | no | Defaults to `<APP_URL>/casdoor/callback` |
| `CASDOOR_ORGANIZATION` | no | Defaults to `yotech` |
| `CASDOOR_APP_NAME` | no | Defaults to `yotech` |
| `CASDOOR_AUTO_PROVISION_USERS` | no | Defaults to `true`. Set to `false` to allow only users already invited in DocuSeal |
| `CASDOOR_DEFAULT_ACCOUNT_ID` | no | Account used for auto-provisioned users (defaults to the first account) |
| `CASDOOR_DEFAULT_ACCOUNT_NAME` | no | Account created on the first Casdoor login (defaults to the organization name) |

Register `<APP_URL>/casdoor/callback` as the redirect URL of the Casdoor
application. On the first Casdoor login, if no DocuSeal user exists yet, an
account and its first administrator are created automatically.

## SMS Befiana

Invitation SMS is sent through the Befiana SMS API v2. The key can be entered in
**Settings → SMS Befiana** (stored encrypted in `EncryptedConfig`, per account),
or supplied through the server environment as a fallback. The stored key takes
precedence over the environment variable:

```env
BEFIANA_SMS_API_KEY=bf_sms_xxxxxxxx.xxxxxxxxxxxxxxxx
# Optional, defaults to https://api.befiana.cloud/api/sms/v2/messages/
BEFIANA_SMS_URL=https://api.befiana.cloud/api/sms/v2/messages/
```

| Variable | Required | Description |
| --- | --- | --- |
| `BEFIANA_SMS_API_KEY` | no | Fallback key with the `sms.send` capability, used when none is saved in Settings → SMS Befiana |
| `BEFIANA_SMS_URL` | no | Messages endpoint; override only for a proxy or a sandbox |

Phone numbers are normalized to E.164: `+261…`, `00261…`, `261…` and local
Malagasy `0XXXXXXXXX` forms are all accepted. The default sender name configured
on the Befiana organization is used. Credits and delivery status are visible in
BEFIANA Cloud; sent messages are recorded in the submission events as
`send_sms` (and failures as `fail_sms`).

## YoSign embedding (ERP, portail)

Self-hosted instances serve real embed scripts at `/js/form.js` and
`/js/builder.js` (iframe + événements `init` / `load` / `completed`).

Set `EMBED_ALLOWED_ORIGINS` to the HTTPS origins allowed to frame signing
pages (e.g. your YoTech ERP). See
[docs/yotech-embedding-erp.md](docs/yotech-embedding-erp.md) for the contract
/ quote flow with the API and `<docuseal-form>`.

## For Businesses
### Integrate seamless document signing into your web or mobile apps with DocuSeal

At DocuSeal we have expertise and technologies to make documents creation, filling, signing and processing seamlessly integrated with your product. We specialize in working with various industries, including **Banking, Healthcare, Transport, Real Estate, eCommerce, KYC, CRM, and other software products** that require bulk document signing. By leveraging DocuSeal, we can assist in reducing the overall cost of developing and processing electronic documents while ensuring security and compliance with local electronic document laws.

[Book a Meeting](https://www.docuseal.com/contact)

## License

Distributed under the AGPLv3 License with Section 7(b) Additional Terms. See [LICENSE](https://github.com/docusealco/docuseal/blob/master/LICENSE) and [LICENSE_ADDITIONAL_TERMS](https://github.com/docusealco/docuseal/blob/master/LICENSE_ADDITIONAL_TERMS) for more information.
Unless otherwise noted, all files © 2023-2026 DocuSeal LLC.

## Tools

- [Signature Maker](https://www.docuseal.com/online-signature)
- [Sign Document Online](https://www.docuseal.com/sign-documents-online)
- [Fill PDF Online](https://www.docuseal.com/fill-pdf)
