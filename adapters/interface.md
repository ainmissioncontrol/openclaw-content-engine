# Adapter Interface Specification

All adapters follow the same input/output contract so skills don't need to know which backend is active.

## CMS Adapter (publish blog post)

### Input (stdin JSON)
```json
{
  "title": "How to Raise Venture Capital in 2026",
  "slug": "how-to-raise-venture-capital-2026",
  "content": "<p>Full HTML content...</p>",
  "excerpt": "A guide to modern fundraising strategies.",
  "meta_description": "Learn how to raise venture capital...",
  "tags": ["fundraising", "venture-capital"],
  "category": "Strategy",
  "status": "publish",
  "featured_image_url": "https://example.com/image.jpg"
}
```

### Output (stdout JSON)
```json
{
  "success": true,
  "id": "12345",
  "url": "https://example.com/blog/how-to-raise-venture-capital-2026",
  "platform": "wordpress"
}
```

## CRM Adapter (manage contacts)

### Input (stdin JSON)
```json
{
  "action": "create|update|score|list",
  "contact": {
    "email": "jane@example.com",
    "first_name": "Jane",
    "last_name": "Smith",
    "tags": ["lead", "webinar-attendee"],
    "score": 75,
    "custom_fields": {
      "company": "Acme Corp",
      "role": "CEO"
    }
  }
}
```

### Output (stdout JSON)
```json
{
  "success": true,
  "id": "contact_abc123",
  "platform": "hubspot"
}
```

## Email Adapter (send campaign)

### Input (stdin JSON)
```json
{
  "action": "send|schedule|draft",
  "subject": "The fundraising mistake costing you millions",
  "preview_text": "And how to fix it in 5 minutes",
  "html_body": "<p>Full HTML email...</p>",
  "audience": "all|segment_id",
  "send_at": "2026-03-15T10:00:00Z"
}
```

### Output (stdout JSON)
```json
{
  "success": true,
  "id": "campaign_xyz789",
  "platform": "mailchimp",
  "recipients": 1234
}
```

## Error Response (all adapters)
```json
{
  "success": false,
  "error": "401 Unauthorized — check API key",
  "platform": "wordpress"
}
```
