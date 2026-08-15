# Lucid newsletters

Coolify-compatible Listmonk deployment for consent-based newsletters delivered through Amazon SES. The stack is based on Coolify's Listmonk service template, but uses current immutable image pins, automatic idempotent database migrations, bounded worker resource usage, and AWS SES feedback infrastructure.

## Architecture

```text
Internet --HTTPS--> Coolify proxy on worker --> Listmonk --> PostgreSQL volume
                                              |
                                              +--STARTTLS/587--> Amazon SES

Amazon SES --bounce/complaint--> encrypted SNS topic --HTTPS--> Listmonk webhook
```

Deploy this application to the **Coolify worker**, not the controller. Public application traffic already terminates on the worker, Listmonk is an application workload, and its only additional internet egress is SES SMTP on TCP 587. The controller should remain a management plane.

No EC2 instance or AMI identifier is embedded here. An AWS account scan on 2026-08-14 found no retained AMIs, instances, or launch templates in any enabled region; the sibling `coolify-aws` project currently creates and removes disposable import-validation artifacts.

## Versions

- Listmonk `v6.2.0`, the latest stable release verified on 2026-08-14, pinned to an immutable multi-architecture digest.
- PostgreSQL `18.6-alpine`, pinned to an immutable multi-architecture digest.
- Images are deliberately tag-and-digest pinned. Update both values in a reviewed change after reading release notes and taking a database backup.

## Deploy with Coolify

1. Add this GitHub repository to Coolify as an **Application** using the Docker Compose build pack.
2. Select the worker server as the destination and `/compose.yaml` as the Compose file.
3. Assign an HTTPS hostname to the `listmonk` service on container port `9000`, for example `newsletter.heartlandta.org`.
4. Confirm that Coolify generated `SERVICE_USER_POSTGRES`, `SERVICE_PASSWORD_64_POSTGRES`, and `SERVICE_PASSWORD_64_LISTMONK`. Do not replace them with credentials committed to Git.
5. Deploy. Retrieve the generated Listmonk admin password from the application's environment variables and sign in as `admin`.
6. Complete [the SES and Listmonk configuration](docs/aws-ses.md) before importing subscribers or sending a campaign.

The Compose stack publishes no host ports. Coolify's proxy is the only public entry point, PostgreSQL stays on the private Compose network, and persistent state lives in named volumes managed by Coolify/Docker.

## Required worker network change

The sibling `coolify-aws` configuration currently permits worker egress only on TCP 443 and 8448. Add SES submission port 587 to the worker security group input:

```hcl
application_outbound_tcp_ports = [443, 587, 8448]
```

Do not open inbound SMTP ports and do not request removal of the EC2 port-25 throttle. Listmonk submits mail to SES with STARTTLS on port 587.

## AWS state discovered on 2026-08-14

SES is configured in `us-east-2` with healthy, verified DKIM and custom MAIL FROM identities for:

- `heartlandta.org` and `info@heartlandta.org`
- `psychedelickc.org` and `info@psychedelickc.org`
- `safejourneysanctum.org` and `info@safejourneysanctum.org`

Account-level suppression already covers bounces and complaints. The remaining blockers are:

- SES production access is disabled; the sandbox quota is 200 messages/day and 1 message/second.
- No SNS topic or Listmonk HTTPS feedback subscription exists.
- The future worker security group must allow outbound TCP 587.

The OpenTofu configuration under [`infra/ses-feedback`](infra/ses-feedback/README.md) addresses the SNS feedback gap after the Listmonk HTTPS hostname is live.

## Operations

- [SES delivery and bounce configuration](docs/aws-ses.md)
- [Consent and subscriber handling](docs/consent.md)
- [Backups, upgrades, and monitoring](docs/operations.md)

Run local static checks with:

```bash
make check
```
