# Account

Status: planned

Nothing is built yet; this describes the behaviour as designed. The user signs in to an account to
get the storages attached to it on this device, and signs out to remove them again.

## How it works

1. The user signs in. The account server does only three things: it signs the user in, remembers which storages are attached to the account, and issues keys to a storage that last one hour.
2. The core fetches the account's storages and their keys from the server and keeps the session (proposed, P-05).
3. Files never travel through the server: the app reads and writes the bucket directly.

## Rules and edge cases

- Signing out removes every storage that came from the account from the device.
- The server runs on AWS Lambda and costs nothing while idle; registration is closed and there is one user for now (proposed, P-04: from the Cognito row of the service stack).

See [The account server](../../../.agents/ARCHITECTURE.md#the-account-server-appsserver-decided) in the architecture file.

## Where it runs

- Desktop, Android and web. The web version works only through an account (proposed, P-07).
- Invariants: I-1 (files never pass through the account server). See [the invariants](../../../.agents/ARCHITECTURE.md#invariants).

## Decisions

No decisions recorded yet in [decisions.md](decisions.md). The account connection itself is recorded under [storages](../storages/decisions.md).
