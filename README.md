# CloudForge

CloudForge is a demo deployment status page built with Vite and vanilla JavaScript. It displays sample service status, environment, and version information. The uptime counter starts when the page loads.

## Run locally

With Node.js 20.19+ (20.x) or 22.12+, run these commands from the project root.

```sh
npm ci
npm run dev
```

Open the local URL printed by Vite. Run `npm run build` to generate the production files in `dist/`.

## Build and deployment

The [GitHub Actions workflow](.github/workflows/ci.yaml) builds the frontend and audits npm dependencies in parallel. It then builds the Nginx container, reports image vulnerabilities with Trivy, and publishes the image to Amazon ECR.

Terraform provisions the AWS network and EC2 instance. Ansible installs Docker on EC2, pulls the image from ECR, and runs it on port 80.
