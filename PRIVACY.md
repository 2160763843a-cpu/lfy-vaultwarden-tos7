# Privacy Policy — Vaultwarden (Community) for TerraMaster TOS 7

Last updated: 2026-12-31
Publisher: LFY (community packaging, unofficial)
Contact: 2160763843a@gmail.com
Upstream project: https://github.com/dani-garcia/vaultwarden (AGPL-3.0)

This package is an unofficial community packaging of the open-source
Vaultwarden. It runs entirely on your own TerraMaster NAS. The publisher (LFY)
does not operate any server for this app and does not collect, receive, or
have access to any of your data.

## What data the app stores, and where

The app stores your encrypted vault data (the server only stores ciphertext; your master password never leaves your device) in its data directory on your NAS:
`DockerAppData/lfy-vaultwarden/data`. No data is sent to the publisher.

## Retention period

Data is retained only on your NAS, for as long as you keep the app and its
data directory. There is no cloud copy held by the publisher. Deleting the
app together with its data directory permanently deletes all stored data.

## Third-party API usage (disclosure)

No third-party APIs are called by default. Optional SMTP sending, if you configure it, sends mail through the mail server you specify.

## User rights: access, correction, deletion

Because all data lives on your own NAS under your control:

- Access: the stored data is in `DockerAppData/lfy-vaultwarden/data` on your NAS,
  and is visible through the app's own interface.
- Correction: edit or update your data through the app's interface at any
  time.
- Deletion: delete the app and its data directory
  (`DockerAppData/lfy-vaultwarden/data`) to erase all stored data.
- Questions or requests: 2160763843a@gmail.com. Since the publisher holds
  no copy of your data, deletion on your NAS is complete and immediate.

## Security measures

- The container runs as a non-root user, without privileged mode or host
  networking.
- The app listens on your local network only; do not expose it directly to
  the internet. If remote access is needed, put it behind a reverse proxy
  with HTTPS and authentication.
- Logs stay inside the container on your NAS and are not transmitted
  anywhere. Avoid sharing raw logs publicly, as they may contain
  identifiers or tokens from your own usage.

## Changes

Material changes to this policy will be published in this repository
(https://github.com/2160763843a-cpu/lfy-vaultwarden-tos7) with an updated date.
