# Security policy

Until a stable release exists, fixes target the current development branch. After release, fixes target the latest stable minor line. Maintainers will assess backports for serious issues.

Report vulnerabilities privately through [GitHub private reporting](https://github.com/mohamedibrahim33/app_update_controller/security/advisories/new) if enabled. Otherwise ask the [owner](https://github.com/mohamedibrahim33) for a private contact channel without posting technical details. Include the affected version, minimal sanitized configuration, impact and reproduction steps. Coordinate disclosure after a fix has been prepared.

## Deployment boundaries

- Treat policy delivery as privileged. Limit who can publish policy changes and retain a rollback configuration.
- Keep credentials outside app bundles, JSON rules, issue reports and logs. Use trusted HTTPS hosts. Restrict store navigation to the exact app listing.
- Test both a server outage and a malformed document before enabling strict mode. Provide retry and support paths during downtime.
- Enforce access controls at your backend. Users can modify client code and locally cached policies.
- Confirm the replacement is available to all affected users before raising a minimum version or recalling a build.
