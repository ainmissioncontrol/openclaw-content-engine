# Adapters — Backend-Agnostic Integration Layer

Adapters translate generic agent commands into platform-specific API calls. Your skills say "publish this blog post" — the adapter handles whether that means WordPress, Supabase, Webflow, or Ghost.

## How It Works

The bootstrap script reads your `config.yaml` and symlinks the correct adapter files:

```
adapters/cms.sh    → adapters/wordpress/cms/publish.sh   (if cms: wordpress)
adapters/crm.sh    → adapters/hubspot/crm/contacts.sh    (if crm: hubspot)
adapters/email.sh  → adapters/mailchimp/email/send.sh     (if email: mailchimp)
```

Your skills call the generic scripts. The adapter handles the platform details.

## Supported Backends

### CMS (Blog Publishing)
| Platform | Status | Notes |
|----------|--------|-------|
| WordPress | Ready | WP REST API v2, requires app password |
| Supabase | Ready | Direct table insert, requires service key |
| Webflow | Ready | CMS API, requires collection ID |
| Ghost | Ready | Admin API, requires admin key |

### CRM (Contact Management)
| Platform | Status | Notes |
|----------|--------|-------|
| GoHighLevel | Ready | v2 API, requires Version header |
| HubSpot | Ready | v3 API, standard auth |
| Salesforce | Stub | OAuth flow, needs implementation |

### Email
| Platform | Status | Notes |
|----------|--------|-------|
| GHL Email | Ready | Uses GHL campaigns API |
| Mailchimp | Ready | Marketing API v3 |
| ConvertKit | Stub | Broadcasts API |

## Adding a New Adapter

Create a directory under `adapters/[platform]/[type]/` with these scripts:
- `publish.sh` (for CMS) — accepts title, content, metadata as args
- `contacts.sh` (for CRM) — accepts contact data as JSON
- `send.sh` (for email) — accepts subject, body, audience as args

Each script must:
1. Source `.env` for credentials
2. Accept standard input format (defined in `adapters/interface.md`)
3. Return JSON response with status and ID
4. Exit 0 on success, 1 on failure
