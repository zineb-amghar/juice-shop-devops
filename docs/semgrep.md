# Semgrep Security Analysis

## 1. Objective

Semgrep was used to perform a static application security testing (SAST) analysis of the OWASP Juice Shop source code.

The objective was to identify potentially insecure coding patterns and security weaknesses in the application source code without executing the application.

## 2. Environment

| Component | Value |
|---|---|
| Project | OWASP Juice Shop |
| Tool | Semgrep |
| Semgrep version | 1.189.0 |
| Operating system | Windows |
| Runtime | Python 3.14.2 |
| Ruleset | p/security-audit |
| Scan scope | routes, lib, frontend |

## 3. Configuration

The scan used the official Semgrep `p/security-audit` ruleset.

The configuration was validated before execution:

```powershell
semgrep scan --config p/security-audit --validate
```

Validation result:

- Configuration valid.
- 0 configuration errors.
- 225 rules found in the configuration.

## 4. Scan Execution

The following command was used:

```powershell
semgrep scan --config p/security-audit --json --output semgrep-report.json routes lib frontend
```

The scan completed successfully.

### Scan Summary

| Metric | Result |
|---|---:|
| Files scanned | 803 |
| Rules in configuration | 225 |
| Rules executed | 30 |
| Findings | 5 |
| Blocking findings reported | 5 |
| Skipped files due to size | 1 |
| Files excluded by .semgrepignore | 2 |
| Approximate execution time | 7 seconds |

Note: The scan targeted the `routes`, `lib`, and `frontend` directories. It did not cover the entire repository. The 225 rules represent the rules available in the configuration; 30 rules were applicable and executed during this scan.

## 5. Findings Overview

All five findings were reported with Semgrep severity `WARNING`.

| # | Rule | File | Line | Severity |
|---|---|---|---:|---|
| 1 | generic.html-templates.security.unquoted-attribute-var.unquoted-attribute-var | frontend/src/app/navbar/navbar.component.html | 17 | WARNING |
| 2 | generic.html-templates.security.unquoted-attribute-var.unquoted-attribute-var | frontend/src/app/purchase-basket/purchase-basket.component.html | 16 | WARNING |
| 3 | javascript.jsonwebtoken.security.jwt-hardcode.hardcoded-jwt-secret | lib/insecurity.ts | 54 | WARNING |
| 4 | javascript.express.security.audit.possible-user-input-redirect.unknown-value-in-redirect | routes/redirect.ts | 18 | WARNING |
| 5 | javascript.lang.security.audit.unknown-value-with-script-tag.unknown-value-with-script-tag | routes/videoHandler.ts | 71 | WARNING |

## 6. Detailed Findings Analysis

### Finding 1 — Unquoted HTML Attribute

**Location:** `frontend/src/app/navbar/navbar.component.html:17`

The HTML template contains a dynamic value in an unquoted attribute:

```html
<img [src]="logoSrc" class="logo" alt={{applicationName}}>
```

Semgrep warns that dynamic attribute values should be quoted.

**Suggested improvement:**

```html
<img [src]="logoSrc" class="logo" [alt]="applicationName">
```

**Assessment:** Template syntax issue requiring correction and validation. This finding alone does not prove an exploitable XSS vulnerability.

### Finding 2 — Unquoted HTML Attribute

**Location:** `frontend/src/app/purchase-basket/purchase-basket.component.html:16`

A dynamic value is also used without quotes:

```html
<img [src]="'assets/public/images/products/'+element.image" alt={{element.name}}
  class="img-responsive img-thumbnail">
```

**Suggested improvement:**

```html
<img [src]="'assets/public/images/products/'+element.image"
  [alt]="element.name" class="img-responsive img-thumbnail">
```

**Assessment:** Template syntax issue requiring validation. No successful exploitation was demonstrated.

### Finding 3 — Hardcoded JWT Private Key

**Location:** `lib/insecurity.ts:21` (hardcoded private key definition); `lib/insecurity.ts:54` (JWT signing usage).

The analysis identified a hardcoded RSA private key in the source code. The key is used by the JWT signing function.

Relevant code structure:

```typescript
export const authorize = (user = {}) =>
  jwt.sign(user, privateKey, {
    expiresIn: '6h',
    algorithm: 'RS256'
  })
```

**Security impact:**

Hardcoding a private signing key in source code can expose the integrity and authenticity of JWT tokens if the key is accessible to unauthorized parties.

**Assessment:** Confirmed hardcoded private-key exposure in source code. Whether the key is used in a production environment or is only a demonstration/test key has not been established.

**Recommendation:** Store private keys securely outside source code, use environment-based secret management, and rotate any key that may have been exposed or used in a real environment.

### Finding 4 — Possible User-Controlled Open Redirect

**Locations:** `routes/redirect.ts:18` (user-controlled redirect destination); `lib/insecurity.ts:133-136` (allowlist validation and substring matching).

The route retrieves a destination from a query parameter:

```typescript
const toUrl: string = query.to as string
```

The URL is checked using:

```typescript
security.isRedirectAllowed(toUrl)
```

The allowlist validation uses substring matching:

```typescript
url.includes(allowedUrl)
```

**Security concern:**

Substring matching may accept URLs that contain an allowed URL as part of a larger attacker-controlled URL.

This can potentially allow redirection to an untrusted destination.

**Assessment:** Weak URL validation was identified. Exploitability was not confirmed through an active test.

**Recommendation:** Parse URLs using a URL parser and compare the normalized origin or hostname against an explicit allowlist. Avoid substring-based URL validation.

### Finding 5 — Potential XSS Through Subtitle Injection

**Location:** `routes/videoHandler.ts:71`

The application inserts subtitle content directly into a script element:

```typescript
compiledTemplate = compiledTemplate.replace(
  '<script id="subtitle"></script>',
  '<script id="subtitle" type="text/vtt" data-label="English" data-lang="en">' + subs + '</script>'
)
```

The subtitle content is loaded from the configured VTT file:

```typescript
const subtitles = config.get<string>('application.promotion.subtitles') ?? 'owasp_promo.vtt'
```

The default file is:

`data/static/owasp_promo.vtt`

The startup restoration function copies this file into the frontend distribution directory when that directory exists.

The inspected default VTT file contained ordinary subtitle text, with no visible JavaScript payload.

**Security concern:**

Direct insertion into a script element creates a potential script-context injection risk if the subtitle content can be modified or controlled by an attacker.

**Assessment:** Unsafe HTML/script-context insertion confirmed. External exploitability was not confirmed.

**Recommendation:** Avoid concatenating untrusted content into script elements. Use a safe data-transfer mechanism, such as JSON serialization in an appropriate non-executable data context, and validate the content according to its intended format.

## 7. Limitations

- The scan covered only `routes`, `lib`, and `frontend`.
- Semgrep analyzed tracked files in the selected scope.
- One file larger than 1 MB and two files matched by `.semgrepignore` were skipped.
- Findings require manual review to determine their actual security impact.
- No active exploitation or penetration testing was performed as part of this Semgrep scan.
- The results represent the state of the repository at the time of analysis.

## 8. Conclusion

Semgrep successfully completed a static security analysis of the selected OWASP Juice Shop source directories.

The scan reported five warnings involving HTML template attributes, JWT key management, redirect validation, and potential script-context injection.

Manual analysis confirmed a hardcoded private key in the source code, weak substring-based redirect validation, and direct subtitle insertion into a script element. However, the external exploitability of the redirect and subtitle findings was not established.

Semgrep provided useful additional security insights and helped identify areas requiring further review and remediation.


## 9. Screenshots Evidence

The following screenshots provide visual evidence of the Semgrep installation, configuration validation, scan execution, and detected findings.

| Screenshot | Description |
|---|---|
| `semgrep-version.png` | Installed Semgrep version (1.189.0). |
| `semgrep-rules-validation.png` | Successful validation of the security ruleset. |
| `semgrep-scan-summary.png` | Scan execution summary and statistics. |
| `semgrep-findings-01.png` | Details of findings 1, 2, and 3. |
| `semgrep-findings-02.png` | Details of findings 4 and 5. |

All screenshots are stored in `screenshots/semgrep/`.
