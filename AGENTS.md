# Engineering conventions

Read README.md, docs/ARCHITECTURE.md and docs/ROADMAP.md before changes. Preserve phase identifiers and feature boundaries.

- Prefer the simplest durable design that satisfies actual security, performance, maintainability and product requirements. Avoid speculative abstractions, duplicate sources and unnecessary infrastructure.
- Match the approved visual reference; do not redesign without approval. Use shared design tokens and components; missing reference material is a blocker for visual acceptance.
- Use feature-first Flutter, BLoC for feature state, GetIt at composition roots, GoRouter for navigation and a single API contract. Keep business authorization on the server. Test fixtures never become production data sources.
- Public repository: no credentials, private source, internal infrastructure, personal data or assets without redistribution permission, including history, logs and artifacts.
- Use pinned dependencies/actions and commit the application lockfile. Hosted CI must not access administrative infrastructure or signing keys. Use branches and reviewed changes.
- Test affected code and negative cases; distinguish source, verified build, installed and accepted. Only claim executed tests and real platform evidence. Keep documentation concise and current.
