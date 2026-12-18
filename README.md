# CloudForge

CloudForge is a deployment dashboard served by Nginx. The status API reports service health and uptime. The deployment API provides the environment, version, Git commit, and deployment time. The dashboard refreshes both APIs every 15 seconds and displays the data that remains available during a service outage.

## Run locally

### Docker Compose

From the project root, build and start the frontend and both APIs.

```sh
docker compose up --build --wait
```

Open [http://localhost:8080](http://localhost:8080). Nginx serves the dashboard and routes `/api/status` and `/api/deployment` to the API containers. Stop the stack with `docker compose down`.

### Vite development server

From the project root, install the frontend dependencies with `npm ci`. Use Node.js 20.19+ (20.x) or 22.12+. Start each backend in a separate PowerShell terminal.

```powershell
$env:PORT = '8081'; node services/status/server.mjs
```

```powershell
$env:PORT = '8082'; node services/deployment/server.mjs
```

In a third terminal, start Vite.

```sh
npm run dev
```

Open the local URL printed by Vite. Run `npm run build` to generate the production files in `dist/`.

## AWS deployment

The frontend uses the existing public EC2 instance. The two backends run on private EC2 instances in the same Availability Zone. The frontend proxies browser requests to the APIs on their private addresses. It also forwards outbound HTTP and HTTPS so the backend hosts can install Docker and pull from ECR.

The [GitHub Actions workflow](.github/workflows/ci.yaml) builds the frontend and audits npm dependencies, then builds and scans three images with Trivy. Pushes to `main` publish the images to Amazon ECR with the Git commit SHA and `latest` tags. Deploy all three images using the same commit SHA.

1. Run Terraform with the AWS account and local Terraform state for the existing frontend. Set `ssh_allowed_ip` to your current public IPv4 address with a `/32` suffix. Review the plan for the two additional instances and the ECR repositories before applying.

   ```powershell
   $env:TF_VAR_ssh_allowed_ip = 'YOUR_PUBLIC_IPV4/32'
   terraform '-chdir=terraform' init
   terraform '-chdir=terraform' plan
   terraform '-chdir=terraform' apply
   ```

2. Once the three instances are running, export the inventory from PowerShell. If the frontend was stopped and restarted, run `terraform '-chdir=terraform' apply -refresh-only` first so Terraform records its current public IP.

   ```powershell
   terraform '-chdir=terraform' output -json ansible_inventory | Set-Content -Encoding ascii ansible/inventory.generated.json
   ```

3. After GitHub Actions publishes the three images, run Ansible from Linux or WSL. The SSH private key must be available at `~/.ssh/cloudforge` in that environment. Ansible records first-seen SSH host keys and rejects changed keys.

   ```sh
   ansible-playbook -i ansible/inventory.generated.json ansible/playbook.yml \
     -e cloudforge_image_tag=GIT_COMMIT_SHA
   ```

4. Open the URL from `terraform '-chdir=terraform' output -raw frontend_url`. The playbook checks the homepage and both APIs through Nginx.

## Cost controls

The backend instances default to `t3.micro` with standard CPU credits and 8 GiB gp3 disks. The frontend supplies outbound connectivity using its existing public IPv4 address. There is no managed NAT gateway or load balancer in the Terraform configuration. ECR retains five recent images per backend repository.

For a demo environment, stop all three instances from a local AWS CLI session when you finish. EBS and ECR storage can continue to incur charges while the instances are stopped.

```powershell
$cloudforgeInstances = terraform '-chdir=terraform' output -json instance_ids | ConvertFrom-Json
aws ec2 stop-instances --region eu-north-1 --instance-ids $cloudforgeInstances
```
