# Deployment notes

Use this page to record actual lab results. Do not fill in outcomes before running the tests.

| Check | Result |
| --- | --- |
| Terraform fmt / validate | Pending |
| Terraform plan review | Pending |
| AWS cluster deployment | Not run |
| Private connectivity and TLS | Not run |
| SQL smoke test (10,000 synthetic rows) | Not run |
| CloudWatch logs and alarms | Not run |
| Reader failover (optional) | Not run |
| Snapshot restore | Not run |
| Cleanup and billing review | Not run |

## Design decisions

- Reuse a VPC so the module does not take ownership of shared networking.
- Use managed master credentials instead of passing database passwords through Terraform.
- Default to one instance for lab cost control; configure readers for failover practice.
- Keep the pipeline limited to validation; infrastructure changes require manual review.
- Use local state only for individual lab use. Configure encrypted state storage, locking, restricted access and approved deployment roles for shared environments.

## Deployment journal

Add the date, environment (sanitized), change reviewed, outcome, issues found, how they were resolved and any measurements gathered. No production data or customer details.
