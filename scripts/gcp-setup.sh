#!/usr/bin/env bash
# Prepares a NEW GCP project so GitHub Actions can deploy this app to Cloud Run
# (see .github/workflows/cd.yml). Run it once per project.
#
# Usage:
#   ./scripts/gcp-setup.sh <PROJECT_ID> [GITHUB_REPO]
#
# Examples:
#   ./scripts/gcp-setup.sh products-demo-518719                       # this GitHub repo
#   ./scripts/gcp-setup.sh other-demo-123456 mothmane/other-demo      # another GitHub repo
#   REGION=europe-west9 SERVICE=catalog ./scripts/gcp-setup.sh other-demo-123456
#
# Before running:
#   gcloud auth login      (you must be Owner of the project, and billing must be enabled)
#   gh auth login          (you must be admin of the GitHub repo)

# Stop the script as soon as something goes wrong:
#   -e         if a command fails, stop here (don't run the next lines)
#   -u         if we use a variable that doesn't exist (a typo), stop here
#   pipefail   in `cmd1 | cmd2`, if cmd1 fails, stop here too
set -euo pipefail

# gcloud sometimes asks "Do you want to continue (Y/n)?".
# This tells gcloud to never ask, so the script never gets stuck waiting.
export CLOUDSDK_CORE_DISABLE_PROMPTS=1

# ---- Settings ---------------------------------------------------------------
PROJECT_ID="${1:?Usage: $0 <PROJECT_ID> [GITHUB_REPO]}"
GITHUB_REPO="${2:-$(gh repo view --json nameWithOwner -q .nameWithOwner)}"   # e.g. mothmane/products-demo
REGION="${REGION:-europe-west1}"
SERVICE="${SERVICE:-products}"    # Cloud Run service name
REPO="${REPO:-products}"          # Artifact Registry repository (where Docker images are stored)

DEPLOYER_SA="github-deployer@${PROJECT_ID}.iam.gserviceaccount.com"   # used by GitHub Actions
RUNTIME_SA="${SERVICE}-runtime@${PROJECT_ID}.iam.gserviceaccount.com" # used by the running app
PROJECT_NUMBER="$(gcloud projects describe "${PROJECT_ID}" --format='value(projectNumber)')"
WIF_POOL="projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/github"

# Every gcloud command below uses this project (only while the script runs).
export CLOUDSDK_CORE_PROJECT="${PROJECT_ID}"

# ---- 1. Turn on the Google Cloud services we need ----------------------------
echo "==> 1/6 Enabling APIs"
gcloud services enable run.googleapis.com artifactregistry.googleapis.com \
  iam.googleapis.com iamcredentials.googleapis.com sts.googleapis.com \
  cloudresourcemanager.googleapis.com

# ---- 2. Create a place to store the Docker images ----------------------------
echo "==> 2/6 Creating Artifact Registry repository"
gcloud artifacts repositories create "${REPO}" --repository-format docker --location "${REGION}"

# ---- 3. Create two accounts: one for GitHub, one for the app -----------------
echo "==> 3/6 Creating service accounts"
gcloud iam service-accounts create github-deployer --display-name "GitHub Actions deployer"
gcloud iam service-accounts create "${SERVICE}-runtime" --display-name "Cloud Run app"
sleep 30   # new accounts take a few seconds before we can give them rights

# ---- 4. Give GitHub's account the right to push images and deploy ------------
echo "==> 4/6 Giving rights to the deployer account"
gcloud projects add-iam-policy-binding "${PROJECT_ID}" \
  --member "serviceAccount:${DEPLOYER_SA}" --role roles/run.admin
gcloud projects add-iam-policy-binding "${PROJECT_ID}" \
  --member "serviceAccount:${DEPLOYER_SA}" --role roles/artifactregistry.writer
gcloud iam service-accounts add-iam-policy-binding "${RUNTIME_SA}" \
  --member "serviceAccount:${DEPLOYER_SA}" --role roles/iam.serviceAccountUser

# ---- 5. Let GitHub Actions log in to GCP without a password or key -----------
#         (Workload Identity: GCP trusts tokens from GitHub, but only for GITHUB_REPO)
echo "==> 5/6 Connecting GitHub to GCP (Workload Identity)"
gcloud iam workload-identity-pools create github --location global
gcloud iam workload-identity-pools providers create-oidc github \
  --workload-identity-pool github --location global \
  --issuer-uri "https://token.actions.githubusercontent.com" \
  --attribute-mapping "google.subject=assertion.sub,attribute.repository=assertion.repository" \
  --attribute-condition "assertion.repository == '${GITHUB_REPO}'"
gcloud iam service-accounts add-iam-policy-binding "${DEPLOYER_SA}" \
  --role roles/iam.workloadIdentityUser \
  --member "principalSet://iam.googleapis.com/${WIF_POOL}/attribute.repository/${GITHUB_REPO}"

# ---- 6. Save the settings in GitHub, so cd.yml can read them ------------------
echo "==> 6/6 Saving settings as GitHub variables"
gh variable set GCP_PROJECT_ID              -R "${GITHUB_REPO}" --body "${PROJECT_ID}"
gh variable set GCP_REGION                  -R "${GITHUB_REPO}" --body "${REGION}"
gh variable set GCP_SERVICE_ACCOUNT         -R "${GITHUB_REPO}" --body "${DEPLOYER_SA}"
gh variable set GCP_RUNTIME_SERVICE_ACCOUNT -R "${GITHUB_REPO}" --body "${RUNTIME_SA}"
gh variable set GCP_WIF_PROVIDER            -R "${GITHUB_REPO}" --body "${WIF_POOL}/providers/github"
gh variable set CLOUD_RUN_SERVICE           -R "${GITHUB_REPO}" --body "${SERVICE}"
gh variable set GAR_REPO                    -R "${GITHUB_REPO}" --body "${REPO}"

echo "Done! Push to main: after CI passes, the app is deployed to Cloud Run."
