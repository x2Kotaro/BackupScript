# UI-only script responses

Requests denied by `/api/raw/[slug]` receive a VM-obfuscated UI snapshot, not the game implementation. The `ui=1` query explicitly requests this same inert response. It never grants access to the implementation, including for admins and during the legacy ticket rollout.

A snapshot contains only presentation properties read from the uploaded source. Game callbacks, flag handlers, account configuration, webhooks, remote calls, and dynamic expressions are omitted. UI libraries supply visual interactions; their controls get empty callbacks. Game-derived lists and live status values are intentionally absent. Lobby/match branches are collected as UI declarations; an exact runtime-dependent layout requires an explicit reviewed snapshot.

Kaitan's native panels use their original UI constructor with event connections removed and calls restricted to presentation helpers. No farming or reporting loop is included.

New licensed uploads store their UI snapshot in a `vkui` comment beside the existing `vksrc` digest. The original launch check, VM build, and access policy stay unchanged. Saving an existing embedded body does not attempt to reverse its VM. Existing scripts use reviewed seeds in `lib/script-ui-seeds.json` only when their source digest matches, or when the exact older release digest is explicitly reviewed in `lib/script-ui-compat.json`. Those legacy releases use the current UI layout for the same game; they do not claim identical source provenance. A missing or mismatched snapshot fails closed; it never falls back to the real body or un-obfuscated source.

The public loader snapshot resolves the current PlaceId to an explicit `?ui=1` request. UI-library downloads remain on their existing URLs. Unsupported places produce no game execution.

This does not distinguish a legitimate run from a dump made with valid credentials. It changes denied responses, not the trustworthiness of client execution.
