# DevOps and cloud portfolio

I'm Muhammad Bilal Javed, a junior DevOps and cloud engineer in Erfurt, Germany, with a background in physics and photonics. This repository holds my Kubernetes and AWS work, my earlier training projects and my notes. [LinkedIn](https://linkedin.com/in/muhammad-bilaljaved)

## Projects

| Project | What it is | Status |
|---|---|---|
| [Linux Platform](https://github.com/muhammadbilaljaved684-dotcom/Linux-Platform) | Five Linux servers run like a small company's IT: firewall, storage, backups, service desk, central logs, monitoring and alerts | In progress, documented day by day with screenshots |
| [LabOps](docs/labops.md) | A platform on Kubernetes and AWS that processes sensor measurements like the ones I used to take by hand | Code written, checks pass in CI, not deployed yet |
| [EKS with Terraform](cloud-projects/eks-terraform/README.md) | My first EKS file from training, a review of its problems, and a rebuilt version | Tested with a mocked AWS, not applied yet |
| [Guided deployments](cloud-projects/guided-deployments.md) | Microservices on EKS and a DevSecOps pipeline, from my 2024 training | Finished, reviewed again in 2026 |
| [Windows Admin](roadmap/windows-admin/README.md) | Active Directory, DNS, DHCP, Group Policy, recovery drills | Planned |
| [Microsoft 365](roadmap/microsoft-365/README.md) | Entra ID, Intune, Exchange Online, Defender | Planned |

**Short on time?** Start with the [Linux Platform](https://github.com/muhammadbilaljaved684-dotcom/Linux-Platform). It has the most hands-on evidence.

## Where to find each skill

| Skill | Used in | Evidence |
|---|---|---|
| Linux administration | Linux Platform | systemd, LVM, NFS, networking, central logging, with screenshots of each result |
| Monitoring and alerting | Linux Platform | [Prometheus, Grafana and Alertmanager on five servers](https://github.com/muhammadbilaljaved684-dotcom/Linux-Platform/blob/main/docs/progress/day-22-2026-12-03.md) |
| Terraform and AWS | EKS with Terraform, LabOps | [Review and rebuild](cloud-projects/eks-terraform/README.md) · [modules](infra/terraform) |
| Kubernetes and Helm | LabOps, guided deployments | [Helm chart](deploy/helm/labops) |
| CI/CD and GitOps | LabOps | [Pipeline](.github/workflows/ci.yml) · [Argo CD setup](deploy/argocd) |
| Ansible | LabOps | [Server hardening roles](ansible) |
| Documentation | All | [Runbooks](docs/runbooks) · [design decisions](docs/adr) |

## LabOps architecture

This is the design the code in this repository describes. Details, status and how to run it are on the [LabOps page](docs/labops.md).

![LabOps architecture](docs/images/architecture.png)

## Repository map

```
cloud-projects/      Training projects, reviewed and rebuilt
docs/labops.md       LabOps: start here
app/                 LabOps Python service and tests
deploy/              LabOps Helm chart, Argo CD, policies, monitoring
infra/terraform/     LabOps AWS infrastructure
ansible/             LabOps Linux server hardening
chaos/               LabOps failure drill scripts
docs/                Architecture, design decisions, runbooks, setup
knowledge-base/      Notes on DevOps, Linux, Windows Server and DNS
roadmap/             Designs for the Windows and Microsoft 365 projects
```

## License

All rights reserved. See [LICENSE](LICENSE). Projects by other authors are linked, not copied.
