# Consent and subscriber handling

This service is for people who have affirmatively consented to receive each organization's newsletter.

## New subscribers

- Use a public **double opt-in** Listmonk list.
- Enable recording of the double-opt-in IP address if it is appropriate for the organization's privacy policy.
- Store the signup source and consent-language version as subscriber attributes, for example `consent_source`, `consent_version`, and `consent_recorded_at`.
- Protect public forms with Listmonk's supported anti-bot controls and rate limits.

Do not treat submission of an address as consent until the subscriber confirms the opt-in message.

## Imports

Only pre-confirm an imported subscription when the organization can produce the underlying consent record. Preserve source, collection date, and the notice shown at collection. An existing business relationship, event attendance, donated funds, or possession of an address is not by itself a newsletter opt-in.

Import uncertain addresses as unconfirmed and run an opt-in campaign rather than sending the newsletter immediately.

## Unsubscribes and complaints

- Include a visible unsubscribe/preferences link in every message.
- Enable one-click `List-Unsubscribe` headers.
- Never manually re-enable an address blocklisted by a complaint.
- Treat an SES account-level suppression entry as a stop signal even when Listmonk has stale state.
- Keep suppression records when deleting other profile data so the address is not accidentally re-imported.

## Tracking

Consent to receive a newsletter is not automatically consent to individualized behavioral tracking. Decide explicitly whether subscriber-level open and click tracking is necessary. Listmonk can retain aggregate campaign analytics while disabling association with individual subscribers; use the more private setting unless a documented need justifies otherwise.

The organization remains responsible for the laws and policies that apply to its recipients and locations. This repository implements technical controls, not legal advice.
