# AWS Aurora PostgreSQL deployment with Terraform

A personal database engineering lab for building an Aurora PostgreSQL cluster in an existing AWS VPC. The goal is to practice repeatable infrastructure deployments, database security, backups and operational monitoring. This is a reference implementation, not employer code or a claim of a production deployment.

## Architecture

```mermaid
flowchart LR
    App["Application / private SQL client"] -->|TCP 5432| SG["Database security group"]
    subgraph VPC["Existing VPC"]
        SG --> DB["Aurora PostgreSQL cluster"]
        DB --> W["Writer instance"]
        DB --> R["Optional reader instance(s)"]
    end
    DB --> SM["Secrets Manager"]
    DB --> CW["CloudWatch Logs"]
    W --> A["CloudWatch CPU alarm"]
    R --> A
    TF["Terraform"] -. provisions .-> DB
```

The module uses existing private subnets across at least two Availability Zones. Aurora manages writer election; a second instance gives it a failover candidate. The default lab uses only one instance to limit cost, which is not equivalent to multi-instance high availability.

## What's included

- Reusable Terraform module for provisioned Aurora PostgreSQL.
- Explicit subnet group, private database instances and PostgreSQL access restricted to an application security group.
- Encrypted cluster storage, RDS-managed master credentials in Secrets Manager, automated backups, deletion protection and a final snapshot.
- PostgreSQL log export with 30-day retention and per-instance CPU alarms (no notification destination configured).
- Configurable engine version, instance size, reader count and backup retention.
- CI checks for Terraform formatting and validation only. No automatic AWS deployment.

## Prerequisites

- Terraform 1.6 or newer (below 2.0), AWS CLI, an AWS sandbox account and an authorized AWS role.
- An existing VPC, private subnets in at least two AZs, and an application security group in the same VPC. Verify subnet route tables yourself; the module checks VPC and AZ membership, not routing.
- A private client inside the network or an approved private access path. No database traffic from the public internet.
- Review the AWS pricing for Aurora instances, storage, I/O, backups, Secrets Manager and CloudWatch. Deploying this lab can incur charges.

## Run locally

```bash
git clone https://github.com/docking2031-coder/terraform-aws-database-deployment.git
cd terraform-aws-database-deployment
aws sts get-caller-identity
aws rds describe-db-engine-versions --engine aurora-postgresql --region us-east-1 --query 'DBEngineVersions[].EngineVersion' --output table
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your own sandbox network IDs,
# an available engine version and a unique final snapshot ID.
terraform fmt -recursive
terraform init
terraform validate
terraform plan -out=tfplan
terraform show tfplan
# Manual step only after reviewing cost and the plan:
terraform apply tfplan
```

Check that the chosen instance class is available for the selected engine version and region. Use an AWS CLI profile or role rather than committing access keys. Do not publish the tfvars, plan, state, real resource identifiers or credentials. For a team deployment, configure restricted, encrypted remote state with locking; this standalone lab uses local state by default. Commit the provider lock file after a successful initialization.

## Verification and operational practice

1. Confirm the cluster and instances are available in the RDS console, encrypted and not publicly accessible.
2. Confirm the backup retention, deletion protection, subnet group and allowed source security group.
3. From an authorized private client, connect using TLS with certificate verification and credentials obtained securely from Secrets Manager. Use a separate least-privilege role for application traffic.
4. Run the sample SQL in `sql/smoke-test.sql` against the lab database using an authorized role.
5. Check PostgreSQL log export and CPU alarm status in CloudWatch. Configure an approved SNS destination before depending on alarms for incident notification.
6. If you enable a reader, verify its AZ and test failover in the sandbox; reconnect using the cluster endpoint. Record the observed recovery time.
7. Restore a snapshot to a separate test cluster and validate the sample data before reporting recovery results.

## Cleanup

This is a paid AWS lab. When finished, set `deletion_protection = false` in your private tfvars, review the resulting plan and apply that change. Ensure the configured final snapshot name is unique. Then review `terraform plan -destroy` and run `terraform destroy` only when you intend to remove the lab. Keep or explicitly remove retained snapshots according to your requirements; retained snapshots can continue to incur storage charges. Do not perform this sequence on a production cluster.

## Repository layout

```text
main.tf                         Root module
variables.tf                    Deployment settings
versions.tf                     Terraform and AWS provider
outputs.tf                      Endpoints and secret ARN
terraform.tfvars.example        Placeholder configuration
modules/aurora-postgresql/      Reusable Aurora module
scripts/validate.sh             Local and CI validation
.github/workflows/              GitHub Actions validation
sql/smoke-test.sql              Synthetic database validation
docs/deployment-notes.md        Test and design decision log
```

## Project status

Initial lab implementation prepared for review. No AWS resources have been provisioned as part of publishing this repository. Record your actual plan, deployment, validation results and lessons learned in the deployment notes. Do not upload real credentials, customer data or screenshots with sensitive identifiers.

## References

- [Terraform AWS provider: RDS cluster](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/rds_cluster)
- [Terraform AWS provider: cluster instance](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/rds_cluster_instance)
- [Amazon Aurora documentation](https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/CHAP_AuroraOverview.html)
