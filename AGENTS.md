# Repository Guidelines

## Project Structure & Modules
- app/backend: FastAPI service exposing `/inventory` and `/orders`.
- app/frontend: Next.js client (this repo contains the scaffold).
- envs/{dev,prod}: Terraform environment stacks (`main.tf`, `terraform.tfvars`).
- modules/*: Reusable Terraform modules (VPC, ALB, Cognito, DynamoDB, etc.).
- global: Shared Terraform backend/providers.
- .github/workflows: CI workflows.

## Build, Test, and Develop
- Terraform (dev): `cd envs/dev && terraform init && terraform plan && terraform apply` — provision/update infra.
- Validate Terraform: `terraform fmt -check && terraform validate` — format and validate.
- Frontend: `cd app/frontend && npm run dev` — run Next.js locally on port 3000; `npm run build && npm start` for prod.

## Coding Style & Conventions
- Terraform: 2‑space indentation; module/variable names kebab‑case; keep inputs minimal and typed. Run `terraform fmt` before PRs.
- JavaScript/React: Functional components with hooks; inline styles or `style jsx`. Name files in `camelCase` or `PascalCase` for components.
- Python (backend): FastAPI routes under clear prefixes; Pydantic models for I/O; keep handlers small and pure.

## Testing Guidelines
- Infra: Prefer `terraform plan` in PRs; add `-target` for scoped changes when needed. Consider `tflint` if available.
- Frontend: Add tests under `app/frontend/__tests__` (Jest/React Testing Library). Name tests `*.test.jsx`.
- Back end: Use pytest for route and model tests; name tests `test_*.py`.

## Commits & Pull Requests
- Commits: Imperative, concise subject (<= 72 chars). Example: `feat(frontend): product grid and order modal`.
- PRs: Include purpose, scope, before/after notes, and screenshots for UI. Link issues, note breaking changes and rollout steps.

## Security & Config
- Do not commit secrets; prefer AWS SSM/Secrets Manager or TF vars. Keep state backends locked and remote. Validate CORS for the ALB URL.

## Architecture Overview
- ALB fronts the FastAPI backend; Next.js fetches via the ALB URL. Terraform composes AWS resources via modules; envs drive configuration.

