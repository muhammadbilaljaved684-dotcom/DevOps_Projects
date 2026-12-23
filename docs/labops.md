# LabOps

[Back to the portfolio](../README.md)

**A production-style platform for processing scientific measurement data, defined entirely as code.**

Instruments in a lab produce spectra (here: optically detected magnetic resonance from NV centres in diamond). A hardened Linux edge server ships them to a Kubernetes platform on AWS, which fits the resonance dips, derives the magnetic field, and serves the results. Everything around that small app is the point of the project: infrastructure as code, GitOps delivery, supply-chain security, identity, SLO-based alerting, and planned failure drills.

> I built this because I used to take these measurements by hand during my MSc in photonics. The physics is real; the platform is how a company would run it.

**Status:** the code is written, and the app and platform checks passed in GitHub Actions in October 2026. It is not deployed yet, so there are no measured results. The plan is a Kubernetes cluster on my own VMs first, then AWS EKS.

---

## What this demonstrates

| Area | What's in the repo | Where |
|---|---|---|
| Infrastructure as code | VPC, EKS (AL2023, access entries, KMS, audit logs), IRSA roles, S3, budget alarm. Remote state with S3-native locking | `infra/terraform` |
| CI/CD | Lint, tests (80% coverage gate), build, **blocking** CVE scan, SBOM, keyless signing; actions pinned by SHA | `.github/workflows/ci.yml` |
| GitOps | Argo CD app-of-apps, dev auto-sync, prod only via reviewed PR inside a sync window; rollback = `git revert` | `deploy/argocd` |
| Kubernetes | Helm chart: probes done right, PDBs, topology spread, HPA, NetworkPolicies, restricted pod security | `deploy/helm/labops` |
| Policy as code | Kyverno CEL policies (`ImageValidatingPolicy`, `ValidatingPolicy`): only images **signed by this repo's CI** run; no `:latest`; limits required. Restricted PSS via native Pod Security Admission. Policies have unit tests | `deploy/policies` |
| Observability | Multi-window, multi-burn-rate SLO alerts (Google SRE Workbook), recording rules, Grafana dashboard, runbook links on every alert. Alerts are unit-tested with `promtool` in CI | `templates/prometheusrule.yaml`, `deploy/monitoring/tests` |
| Data & DR | CloudNativePG (HA Postgres, failover, S3 PITR backups), Velero namespace backups, timed restore drill | `templates/postgres.yaml`, `chaos/` |
| Identity | Microsoft Entra ID SSO for Argo CD and Grafana; access by Entra group, managed with Terraform | `infra/terraform/modules/entra-sso` |
| Linux administration | Ansible: CIS-style hardening, nftables, auditd, journald, auto-patching, rolling patch play, OpenSCAP before/after scan, systemd-sandboxed uploader | `ansible/` |
| Reliability practice | Four scripted game days and a postmortem template | `chaos/`, `docs/game-days` |
| Cost | Spot nodes, single NAT, lifecycle rules, budget alarm, `make aws-down` | `docs/cost.md` |

## Architecture

**Target design (planned):** run it on my own VMs first, move it to EKS with one Git change, then let a guarded AI help during incidents.

![LabOps target design](images/labops-target-design.png)

**Real architecture (planned):** every server, node, subnet and tool, on-premises Kubernetes first and then AWS EKS.

![LabOps real architecture](images/labops-real-architecture.png)

**Current AWS build** (what the code in this repo creates today):

![LabOps architecture](images/architecture.png)

The same flow as a diagram GitHub renders natively:

```mermaid
flowchart LR
  subgraph Lab["Lab (Linux edge server, Ansible-managed)"]
    I[Instrument] -->|CSV| O[/outbox/]
    O -->|systemd path unit| U[labops-upload]
  end

  subgraph GH["GitHub"]
    C[ci.yml<br/>test · scan · SBOM · sign] -->|image| R[(GHCR)]
    C -->|bump tag| G[(Git: values-dev.yaml)]
    P[promote PR] --> G2[(Git: values-prod.yaml)]
  end

  subgraph AWS["AWS (Terraform)"]
    subgraph EKS["EKS"]
      A[Argo CD] -->|sync| NS
      K[Kyverno<br/>verify signature] -.admits.-> NS
      subgraph NS["labops-prod"]
        GW[Gateway] --> IN[ingest-api]
        GW --> RE[results-api]
        IN --> Q[(Redis queue)]
        Q --> W[worker x N]
        W --> PG[(Postgres<br/>CloudNativePG)]
        RE --> PG
      end
      M[Prometheus · Grafana<br/>Alertmanager] -.scrape.-> NS
    end
    S3[(S3 raw data<br/>+ backups)]
  end

  U -->|HTTPS| GW
  IN -->|IRSA, no keys| S3
  PG -->|WAL archive| S3
  G --> A
  G2 --> A
  E[Microsoft Entra ID] -->|SSO + groups| A
  E -->|SSO + groups| M
```

More detail: [docs/architecture.md](architecture.md) · design decisions: [docs/adr](adr)

### Planned: eBPF observability with Pixie (to do)

Prometheus and Grafana show **how much and how often** (the SLO numbers). Pixie adds **who called whom and how slowly, per pod**, without changing the app's code: it uses **eBPF** in each node's kernel to read every HTTP request, Postgres query and DNS call as it passes.

```mermaid
flowchart LR
  subgraph K8S["Kubernetes cluster (on-prem VMs first, then EKS)"]
    subgraph N1["each node"]
      KB[Linux kernel<br/>eBPF hooks] --> PEM[Pixie Edge Module<br/>DaemonSet]
    end
    PEM --> V[Vizier<br/>last ~24 h in cluster memory]
  end
  V --> UI[Pixie UI / px CLI]
  P[Prometheus · Grafana] -. SLO numbers .- UI
```

| Step | What | Result |
|---|---|---|
| 1 | Check every node's kernel supports eBPF (`uname -r`, 4.14 or newer; EKS AL2023 is fine) | nodes ready |
| 2 | Deploy Pixie to the on-prem cluster (`px deploy`) | Edge Module on every node, Vizier running |
| 3 | Run ready-made scripts: `px/service_stats`, `px/http_data` (ingest-api), `px/pgsql_data` (CloudNativePG), `px/net_flow_graph` | request map and slowest calls, no code change |
| 4 | Use it in a game day: slow worker → find the slow pod and query in Pixie, then compare with the Grafana SLO panel | time to find the cause, measured |
| 5 | Repeat on EKS after the move | same view in the cloud |

Status: **planned** – nothing deployed yet. How it differs from Prometheus, Datadog and plain BCC tools is drawn in the Linux Platform repo (Phase 5A).

## The SLO

> **99% of uploaded spectra have a result within 30 seconds**, measured over 30 days.

The worker records upload→result time per job; a job counts as good only if it **succeeded** and finished within 30 s. Alerts page on a 14.4× burn over 1 h (budget gone in ~2 days) or 6× over 6 h, and open a ticket on a slow 3-day leak. Every alert links to a runbook in [docs/runbooks](runbooks).

## Game days (planned)

Each drill has a script and a written expectation. Measured results will be added after the first deployment.

| # | Scenario | Expectation |
|---|---|---|
| 1 | Lose a node | No failed uploads, SLO unaffected |
| 2 | Bad release (50% job failures) | Fast-burn alert in under 5 minutes, `git revert` restores service |
| 3 | Kill the Postgres primary | Failover in under 30 seconds, no data loss |
| 4 | Delete the prod namespace | Restore from backup, recovery time measured |

## Run it

**Locally, free (laptop with Docker):**
```bash
make dev        # docker compose: 3 app roles + Postgres + Redis
make demo       # upload 20 synthetic spectra
open http://localhost:8001
```

**Local Kubernetes (kind), free:**
```bash
make kind-up        # same Helm chart as production
make kind-gitops    # or: Argo CD + Kyverno + monitoring, all from Git
```

**AWS** (≈ USD 6–8 per day while running; destroy afterwards). Step-by-step in [docs/setup.md](setup.md):
```bash
make tf-init TF_STATE_BUCKET=labops-tfstate-<account-id>
make tf-apply && make eks-bootstrap
# ... demo, game days, screenshots ...
make aws-down
```

**Linux edge server** (Vagrant VM, free):
```bash
make edge-up && make edge-scan    # CIS score BEFORE
make edge-harden && make edge-scan # CIS score AFTER
```

## Honest limitations

- Dev and prod share one EKS cluster (separate namespaces) to keep cost down. A real company would separate them by cluster and AWS account; see [ADR 0003](adr/0003-one-cluster-two-namespaces.md).
- Redis is a single in-cluster pod; losing it loses queued jobs (they stay "queued" in the DB and need a re-enqueue, see runbook). A managed queue (SQS) would remove this.
- The Terraform apply role has broad permissions, constrained by *who* can assume it (approved GitHub Environment) rather than by a narrow policy. A permissions boundary would be the next step.

## License

All rights reserved. See [LICENSE](../LICENSE).
