#!/bin/bash

export TF_STATE_NAME=cross-account-roles

terraform init \
  -backend-config="address=${GITLAB_URL}/api/v4/projects/${GITLAB_PROJECT_ID}/terraform/state/${TF_STATE_NAME}" \
  -backend-config="lock_address=${GITLAB_URL}/api/v4/projects/${GITLAB_PROJECT_ID}/terraform/state/${TF_STATE_NAME}/lock" \
  -backend-config="unlock_address=${GITLAB_URL}/api/v4/projects/${GITLAB_PROJECT_ID}/terraform/state/${TF_STATE_NAME}/lock" \
  -backend-config="username=terraform" \
  -backend-config="password=${GITLAB_TOKEN}" \
  -backend-config="lock_method=POST" \
  -backend-config="unlock_method=DELETE" \
  -backend-config="retry_wait_min=5"
