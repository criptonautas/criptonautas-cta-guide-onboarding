# AGENTS.md

One n8n workflow that sends the blog CTA guide by email through Keila, invites new people through authentik, and marks them going on a Discourse event.

## Layout

- `workflows/cta-guia-onboarding.json`: the workflow, with `CAMBIAR-…` and `example.com` in place of private values and no credential ids.
- `keila/email-es.html`, `keila/email-en.html`: transactional templates, with `[[URL_PDF_GUIA]]` and `[[URL_EVENTO]]`.
- `keila/setup-keila.sh`: declares form fields, lists senders, creates templates and test contacts.
- `authentik/cta-alta.yaml`: blueprint for the invitation sign-up flow and the n8n service account.

## Rules

- English in code and comments. Comments explain only the why, in one line.
- Keila data fields (`origen`, `estado`, `usuario`, `pdfs_enviados`, `evento`, `evento_revisado`) and authentik names (`cta-alta-*`) match production: renaming them needs a migration there first.
- Export from n8n, then replace Config values, drop credential ids and the error workflow id before committing. Raw exports never enter this repository.
- After editing the live workflow, publish it again.
- No secrets, no `.env`, no test contacts or their ids, no nginx config.
- Commit prefixes `FEATURE:`, `FIX:`, `DEV:`, `DOCS:`. Short subject, no body, no trailers.
