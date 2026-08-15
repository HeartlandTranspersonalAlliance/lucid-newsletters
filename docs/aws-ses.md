# Amazon SES setup

This deployment sends through Amazon SES in `us-east-2`. Listmonk uses the SES SMTP interface for delivery and receives bounce and complaint notifications through its SES webhook.

## 1. Make Listmonk reachable

Deploy the stack with an HTTPS hostname before applying the feedback infrastructure. SNS must reach this endpoint publicly:

```text
https://YOUR_LISTMONK_HOST/webhooks/service/ses
```

The endpoint confirms its SNS HTTPS subscription automatically. Keep it behind Coolify's normal TLS proxy; do not add authentication middleware in front of this path.

## 2. Configure SNS feedback

The OpenTofu stack creates:

- one Standard SNS topic encrypted with a customer-managed KMS key;
- a least-privilege topic policy allowing only this account's listed SES identities to publish;
- an HTTPS subscription to Listmonk's SES webhook;
- bounce and complaint notification bindings for all domain and email-address identities;
- original headers in notifications so Listmonk can correlate events reliably.

Both domain and `info@...` identities are included because SES uses the most-specific identity's notification settings.

```bash
cd infra/ses-feedback
cp terraform.tfvars.example terraform.tfvars
# Edit listmonk_base_url before continuing.
tofu init
tofu plan
tofu apply
```

Check that the subscription is confirmed:

```bash
aws sns list-subscriptions-by-topic \
  --region us-east-2 \
  --topic-arn "$(tofu output -raw topic_arn)"
```

Do not disable SES email feedback forwarding until the SNS/Listmonk path has passed simulator tests.

## 3. Request production access

The account is currently in the SES sandbox. Verify that the public website explains the newsletter, signup process, unsubscribe process, and privacy policy, then submit a production-access request as marketing mail:

```bash
aws sesv2 put-account-details \
  --region us-east-2 \
  --production-access-enabled \
  --mail-type MARKETING \
  --website-url https://YOUR_PUBLIC_WEBSITE \
  --additional-contact-email-addresses YOUR_OPERATIONS_EMAIL \
  --contact-language EN
```

The request must truthfully describe the actual consent, bounce, and complaint processes. Do not send a real campaign until production access is enabled and the sending quota is appropriate.

## 4. Create SES SMTP credentials

In the SES console for `us-east-2`, open **SMTP settings** and create dedicated SMTP credentials for Listmonk. These are not ordinary AWS access keys and cannot be replaced by the worker's instance profile.

Store the SMTP username and password in Listmonk/Coolify only. Do not commit them, bake them into the bootc image, put them in EC2 user data, or expose them in CI logs.

Configure **Settings > SMTP** in Listmonk:

| Setting | Value while sandboxed |
|---|---|
| Host | `email-smtp.us-east-2.amazonaws.com` |
| Port | `587` |
| Authentication | Login/plain using the SES SMTP credentials |
| TLS | STARTTLS enabled |
| Max connections | `1` |
| Message rate | `1` message/second |

After SES grants a higher sending rate, increase Listmonk's rate deliberately without exceeding the account quota. A single SES SMTP credential can send from all verified identities in this account.

The account already has these configuration sets:

| From domain | Configuration set |
|---|---|
| `heartlandta.org` | `hta-newsletters` |
| `psychedelickc.org` | `pskc-newsletters` |
| `safejourneysanctum.org` | `sjs-newsletters` |

When sending a campaign, set the custom header `X-SES-CONFIGURATION-SET` to the matching value. Never use one organization's configuration set for another organization's From domain.

## 5. Configure Listmonk bounce handling

Under **Settings > Bounces**:

- Enable bounce processing, bounce webhooks, and the SES integration.
- Blocklist after one hard bounce.
- Blocklist after one complaint.
- Treat soft bounces conservatively and review repeated failures before re-enabling an address.

Under **Settings > Privacy**, enable `List-Unsubscribe` headers. Every campaign template must also include Listmonk's visible unsubscribe/preferences URL.

## 6. Test end to end

Create confirmed test subscribers using the SES mailbox simulator addresses:

- `bounce@simulator.amazonses.com`
- `complaint@simulator.amazonses.com`
- `ooto@simulator.amazonses.com`

Send a small test campaign and verify:

1. SES accepts the message.
2. SNS shows a confirmed HTTPS subscription.
3. Listmonk records the bounce or complaint.
4. Hard-bounce and complaint subscribers become blocklisted.
5. SES reputation metrics remain healthy.
