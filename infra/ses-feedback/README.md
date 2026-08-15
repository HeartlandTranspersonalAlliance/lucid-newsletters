# SES feedback infrastructure

This OpenTofu root configures the existing `us-east-2` SES identities to deliver bounce and complaint events to Listmonk through an encrypted Standard SNS topic.

It does not create or modify SES identities, DKIM records, MAIL FROM records, configuration sets, SMTP credentials, sending quotas, or production-access requests.

Apply it only after the Listmonk HTTPS endpoint is healthy:

```bash
cp terraform.tfvars.example terraform.tfvars
# Set the real Listmonk URL.
tofu init
tofu plan
tofu apply
```

`terraform.tfvars` is intentionally not ignored because it should contain identifiers and public URLs only. Never add SMTP credentials or other secrets to it.

The customer-managed KMS key incurs the normal AWS KMS monthly and request charges. It is used because bounce and complaint messages contain recipient identifiers. SES is explicitly granted only `kms:GenerateDataKey*` and `kms:Decrypt`; the SNS topic policy restricts publication to the configured identities in this account.
