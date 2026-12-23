# Guided deployments

Two projects I worked through in 2024 by following public guides. Other people wrote the applications. My part was deploying them and learning how the pieces connect. The review sections are from December 2026, when I read the code again.

## Video-to-audio microservices on EKS

A user uploads a video and gets an email with an ID to download the MP3. Four small Python services do the work, with a message queue between them.

```mermaid
flowchart LR
  U[User] -->|login, upload, download| GW
  subgraph EKS["Amazon EKS"]
    GW[gateway<br/>Flask, NodePort] -->|check login and token| AU[auth<br/>JWT]
    AU --> PG[(PostgreSQL<br/>users)]
    GW -->|store video| MG[(MongoDB GridFS<br/>videos and MP3s)]
    GW -->|message| Q1[[RabbitMQ: video queue]]
    Q1 --> CV[converter]
    CV <-->|read video, store MP3| MG
    CV -->|message| Q2[[RabbitMQ: mp3 queue]]
    Q2 --> NT[notification]
  end
  NT -->|email with file ID| U
```

**Why there is a queue:** converting a video is slow. The gateway answers as soon as the video is stored, and the converter works through the queue at its own speed. If a conversion fails, the message goes back to the queue.

**What I would change before real use**

| In the code | Risk | Change |
|---|---|---|
| Passwords are compared as plain text | A database leak exposes every password | Store password hashes (Argon2 or bcrypt) |
| Every user who logs in gets `admin: True` in the token | No separation of rights | Store the role with the user |
| Secrets are written in the manifests | Anyone who can read the repository has them | External Secrets or Sealed Secrets |
| A failed message returns to the queue forever | One broken video blocks a worker again and again | Limit retries, then use a dead-letter queue |
| RabbitMQ heartbeat is switched off | Dead connections go unnoticed | Keep heartbeats on, convert in a separate thread |

Source: python-microservices by [Berkay542](https://github.com/Berkay542) · Guide: [Video to Audio Converter](https://aws.plainenglish.io/python-microservices-application-video-to-audio-converter-c2e31f9dc68d)

## Netflix clone with a DevSecOps pipeline

The web app is a React front end that reads film data from the TMDB API. The interesting part is the Jenkins pipeline, which checks code and image before Kubernetes gets them.

```mermaid
flowchart LR
  G[GitHub] --> J1
  subgraph J["Jenkins on EC2"]
    J1[Checkout] --> J2[SonarQube<br/>code quality]
    J2 --> J3[npm install]
    J3 --> J4[OWASP<br/>dependency check]
    J4 --> J5[Trivy<br/>file scan]
    J5 --> J6[Docker<br/>build and push]
    J6 --> J7[Trivy<br/>image scan]
  end
  J6 --> H[(Docker Hub)]
  J7 --> K[Kubernetes<br/>kubectl apply]
  H --> K
  P[Prometheus and Grafana] -. metrics .-> J
  P -. metrics .-> K
```

**What I would change before real use**

| In the pipeline | Risk | Change |
|---|---|---|
| Quality gate uses `abortPipeline: false` | Bad code is reported and still shipped | Stop the build when the gate fails |
| Trivy writes to a text file and never fails | Known vulnerabilities reach the cluster | `--exit-code 1 --severity HIGH,CRITICAL` |
| Image is pushed before it is scanned | A vulnerable image is already public | Scan first, then push |
| Tag is always `latest` | No way to tell which version runs, no clean rollback | Tag with the commit SHA |
| API key is passed as a build argument | It can be read from the image history | Keep the key on a small backend service |
| Jenkins runs `kubectl apply` | Jenkins holds the cluster password | Let Argo CD pull from Git |

The [LabOps pipeline](../.github/workflows/ci.yml) in this repository is written with these points in mind: the scan blocks the build, images are signed, and Argo CD does the deployment.

Source: [Aakibgithuber / Deploy-Netflix-Clone-on-Kubernetes](https://github.com/Aakibgithuber/Deploy-Netflix-Clone-on-Kubernetes) · Guide: [End-to-End Netflix Clone Deployment](https://medium.com/@subhampradhan966/end-to-end-netflix-clone-deployment-with-kubernetes-sonarqube-trivy-jenkins-prometheus-and-3aac2d4a9533)
