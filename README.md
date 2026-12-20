[ESPAÑOL](README.es.md) | **ENGLISH**
Maintained by Criptonautas. Not affiliated with or endorsed by n8n, Keila, authentik or Discourse.

# criptonautas-cta-guide-onboarding

Turns an email left in a blog form into a guide PDF, a community account and a seat at an event, with no clicks from anyone. An n8n workflow joins Keila, authentik and Discourse. It runs in production on [criptonautas.co](https://criptonautas.co).

Every 10 minutes, one contact at a time:

1. Takes Keila contacts with `data.origen = cta-guia` that have not been handled yet, at most 20 per run. A contact with a bad email or language is marked `estado = rechazado` so it does not hold the page.
2. Looks the email up in authentik.
3. A member gets the guide and a button to the event. Anyone else gets the guide and a single-use invitation, valid for 7 days and tied to their email.
4. Marks the contact in Keila (`estado`, `usuario`, `pdfs_enviados`).
5. A second branch takes members and invited people from the last 8 days, finds their Discourse account by username and marks them **going** on a [discourse-calendar](https://meta.discourse.org/t/discourse-post-event/69776) event. Anyone without an account yet is checked again every 20 minutes (`evento_revisado`); a username Discourse cannot match is marked `evento = omitido`.

The invitation link travels only inside the email (Keila `assigns`); it is never stored in Keila.

## What you need

- n8n.
- Keila 0.40 or later (transactional messages API), with a form that sends `contact[data][origen]=cta-guia` and `contact[data][lang]=es|en`.
- authentik.
- Discourse with the calendar and event plugin, logging in through authentik with `auth_overrides_username` on and `username_change_period` at 0.
- `bash`, `curl` and `jq` for `keila/setup-keila.sh`.

## Install

1. **authentik.** Edit `target_static` in `authentik/cta-alta.yaml` to your Discourse `/auth/oidc` URL and apply the blueprint. Copy the pk of the `cta-alta` flow. Create an API token for the service account `cta-n8n`.
2. **Keila.** With an API key:

   ```bash
   read -rs KEILA_API_KEY && export KEILA_API_KEY
   export KEILA_URL=https://keila.example.com KEILA_FORM_IDS="nfrm_es nfrm_en"
   bash keila/setup-keila.sh fields
   bash keila/setup-keila.sh senders
   ```

   Replace `[[URL_PDF_GUIA]]` and `[[URL_EVENTO]]` in `keila/email-*.html`, then create the templates and keep their ids:

   ```bash
   bash keila/setup-keila.sh templates
   ```

   For `[[URL_EVENTO]]`, `https://forum.example.com/auth/oidc?origin=` plus the URL-encoded event post logs people in straight away.
3. **Discourse.** Create a user that is neither admin nor moderator, in a group allowed to create events, and make it the author of the event post. Create a single-user API key for it.
4. **n8n.** Import `workflows/cta-guia-onboarding.json` and create these credentials:

   | Name | Type |
   |---|---|
   | `keila-cta-onboarding` | Custom Auth, `{"headers":{"Authorization":"Bearer KEILA_KEY"}}` |
   | `authentik-cta-invitations` | Custom Auth, `{"headers":{"Authorization":"Bearer AUTHENTIK_TOKEN"}}` |
   | `Discourse account` | Discourse API, the single-user key |

5. Fill in the **Config** node:

   | Key | Value |
   |---|---|
   | `keila`, `authentik`, `discourse` | Base URLs, no trailing slash |
   | `sender_id` | Keila sender, from `senders` |
   | `template_es`, `template_en` | Keila template ids, from `templates` |
   | `asunto_es`, `asunto_en` | Email subject per language |
   | `flow_pk`, `flow_slug` | The authentik `cta-alta` flow |
   | `event_post_id` | Id of the event post. Anything that is not a number turns the event branch off |
   | `max_por_corrida` | Contacts per run |

   Set your error workflow under the workflow settings: without one, failures are silent.
6. Try it with a fresh address each time (Keila rejects repeated emails), run the workflow by hand and check the email and the contact data. Then publish it.

   ```bash
   bash keila/setup-keila.sh test you+cta1@example.com es
   ```

## Security and limits

- Keys live only in n8n credentials. Nothing in this repository is a secret; `keila/.env` is ignored by git and the script reads it only with mode 600 or 400.
- The authentik token can only create and read invitations and read users. The Discourse key belongs to a single non-staff user.
- A contact is marked as sent once Keila accepts the message, even if Keila fails later while rendering it.
- The event branch finds people by their authentik username. Someone who already had a Discourse account with another name is never marked going.
- The email lookup in authentik is exact: check how your instance handles case.

## License

Code under [MIT](LICENSE). This README and the email texts under [CC BY-NC-SA 4.0](CC-BY-NC-SA-4.0.txt).
