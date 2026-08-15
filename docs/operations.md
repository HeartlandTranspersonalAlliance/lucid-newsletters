# Operations

## Persistence and backups

Persistent data is split between:

- `postgres-data`: subscribers, lists, settings, campaigns, analytics, and SMTP configuration;
- `listmonk-uploads`: uploaded media stored on the worker.

Configure daily off-host PostgreSQL backups through Coolify to an S3-compatible destination. Back up the uploads volume separately if media is not moved to Listmonk's S3-compatible media backend. Backups contain personal data and SMTP credentials; encrypt them, restrict access, define retention, and periodically test a restore.

Never rely on the EC2 root volume, Docker volume existence, or a bootc rollback as a database backup.

## Upgrades

The Listmonk container runs idempotent install and upgrade commands before starting the server. For each update:

1. Read the Listmonk and PostgreSQL release notes.
2. Take and verify a PostgreSQL backup.
3. Update the human-readable tag and immutable digest together.
4. Validate the Compose file and deploy during a maintenance window.
5. Confirm login, campaign rendering, subscription pages, and SES simulator feedback.

Database downgrades require restoring the backup taken before the upgrade. Changing an image digest back is not a safe database rollback by itself.

PostgreSQL major-version upgrades require an explicit `pg_upgrade` or dump/restore procedure. Never change `18.x` to a new major version and simply restart against the existing volume.

## Monitoring

Monitor at least:

- Coolify container health and restart loops;
- worker disk space under `/var/lib/docker`;
- PostgreSQL backup success and restore age;
- SES daily quota, sending rate, bounce rate, complaint rate, and account health;
- SNS subscription confirmation and Listmonk webhook processing;
- TLS certificate renewal for the public Listmonk hostname.

Keep SES shared IPs for this low-volume or irregular newsletter pattern. A dedicated IP needs steady volume and deliberate warm-up to maintain reputation.

## Incident response

Pause campaigns immediately if complaints spike, the SES account enters review, subscriber consent is disputed, or the SNS feedback path stops working. Fix the feedback path and reconcile suppressed/blocklisted addresses before resuming.

If SMTP credentials are exposed, replace them in SES, update Listmonk, revoke the old IAM-derived SMTP user, and review CloudTrail/SES metrics for unauthorized sends.
