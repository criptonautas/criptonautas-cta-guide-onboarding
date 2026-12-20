[ENGLISH](README.md) | **ESPAÑOL**
Mantenido por Criptonautas. Sin afiliación ni respaldo de n8n, Keila, authentik ni Discourse.

# criptonautas-cta-guide-onboarding

Convierte un email dejado en un formulario del blog en una guía en PDF, una cuenta en la comunidad y un lugar en un evento, sin que nadie haga clic. Un flujo de n8n une Keila, authentik y Discourse. Corre en producción en [criptonautas.co](https://criptonautas.co).

Cada 10 minutos, de a un contacto:

1. Toma los contactos de Keila con `data.origen = cta-guia` que todavía no se atendieron, hasta 20 por corrida. Un contacto con email o idioma inválido queda con `estado = rechazado` para no trabar la página.
2. Busca el email en authentik.
3. Un miembro recibe la guía y un botón al evento. Cualquier otra persona recibe la guía y una invitación de un uso, válida 7 días y atada a su email.
4. Marca el contacto en Keila (`estado`, `usuario`, `pdfs_enviados`).
5. Una segunda rama toma miembros e invitados de los últimos 8 días, busca su cuenta de Discourse por usuario y los anota **going** en un evento de [discourse-calendar](https://meta.discourse.org/t/discourse-post-event/69776). Quien todavía no tiene cuenta se vuelve a revisar cada 20 minutos (`evento_revisado`); un usuario que Discourse no puede encontrar queda con `evento = omitido`.

El enlace de invitación viaja solo dentro del email (`assigns` de Keila); nunca se guarda en Keila.

## Qué necesitás

- n8n.
- Keila 0.40 o posterior (API de mensajes transaccionales), con un formulario que mande `contact[data][origen]=cta-guia` y `contact[data][lang]=es|en`.
- authentik.
- Discourse con el plugin de calendario y eventos, con login por authentik, `auth_overrides_username` activado y `username_change_period` en 0.
- `bash`, `curl` y `jq` para `keila/setup-keila.sh`.

## Instalación

1. **authentik.** Cambiá `target_static` en `authentik/cta-alta.yaml` por la URL `/auth/oidc` de tu Discourse y aplicá el blueprint. Copiá el pk del flujo `cta-alta`. Creá un token de API para la cuenta de servicio `cta-n8n`.
2. **Keila.** Con una API key:

   ```bash
   read -rs KEILA_API_KEY && export KEILA_API_KEY
   export KEILA_URL=https://keila.example.com KEILA_FORM_IDS="nfrm_es nfrm_en"
   bash keila/setup-keila.sh fields
   bash keila/setup-keila.sh senders
   ```

   Reemplazá `[[URL_PDF_GUIA]]` y `[[URL_EVENTO]]` en `keila/email-*.html`, creá las plantillas y guardá sus ids:

   ```bash
   bash keila/setup-keila.sh templates
   ```

   Para `[[URL_EVENTO]]`, `https://forum.example.com/auth/oidc?origin=` más la URL del post del evento codificada hace entrar directo.
3. **Discourse.** Creá un usuario que no sea admin ni moderador, en un grupo que pueda crear eventos, y hacelo autor del post del evento. Creá una API key de un solo usuario para él.
4. **n8n.** Importá `workflows/cta-guia-onboarding.json` y creá estas credenciales:

   | Nombre | Tipo |
   |---|---|
   | `keila-cta-onboarding` | Custom Auth, `{"headers":{"Authorization":"Bearer KEY_DE_KEILA"}}` |
   | `authentik-cta-invitations` | Custom Auth, `{"headers":{"Authorization":"Bearer TOKEN_DE_AUTHENTIK"}}` |
   | `Discourse account` | Discourse API, la key de un solo usuario |

5. Completá el nodo **Config**:

   | Clave | Valor |
   |---|---|
   | `keila`, `authentik`, `discourse` | URLs base, sin barra final |
   | `sender_id` | Remitente de Keila, de `senders` |
   | `template_es`, `template_en` | Ids de las plantillas de Keila, de `templates` |
   | `asunto_es`, `asunto_en` | Asunto del email por idioma |
   | `flow_pk`, `flow_slug` | El flujo `cta-alta` de authentik |
   | `event_post_id` | Id del post del evento. Cualquier cosa que no sea un número apaga la rama del evento |
   | `max_por_corrida` | Contactos por corrida |

   Poné tu flujo de errores en la configuración del workflow: sin él, las fallas pasan en silencio.
6. Probalo con una dirección nueva cada vez (Keila rechaza emails repetidos), corré el flujo a mano y revisá el email y los datos del contacto. Después publicalo.

   ```bash
   bash keila/setup-keila.sh test vos+cta1@example.com es
   ```

## Seguridad y límites

- Las keys viven solo en las credenciales de n8n. Nada en este repo es secreto; `keila/.env` está fuera de git y el script lo lee solo con permisos 600 o 400.
- El token de authentik solo crea y lee invitaciones y lee usuarios. La key de Discourse es de un único usuario sin staff.
- Un contacto queda marcado como enviado apenas Keila acepta el mensaje, aunque Keila falle después al renderizarlo.
- La rama del evento busca a la gente por su usuario de authentik. Quien ya tenía cuenta en Discourse con otro nombre nunca queda going.
- La búsqueda por email en authentik es exacta: revisá cómo maneja mayúsculas tu instancia.

## Licencia

Código bajo [MIT](LICENSE). Este README y los textos de los emails bajo [CC BY-NC-SA 4.0](CC-BY-NC-SA-4.0.txt).
