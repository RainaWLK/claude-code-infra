#!/bin/bash
set -euo pipefail

# usage: eval "$(./aws-mfa.sh)"
# prints export lines for the MFA session credentials on stdout

# long-term access keys live in this profile
#BASE_PROFILE="base"
MFA_ARN="arn:aws:iam::1234567890:mfa/lukeshih"
DURATION=4320   # 12 hours (max 129600 = 36h for IAM users)

read -rp "MFA code: " CODE

# drop session credentials exported by a previous run, so sts uses the long-term keys
# add --profile "${BASE_PROFILE}" to use a separate base profile
read -r AK SK ST EXP < <(env -u AWS_ACCESS_KEY_ID -u AWS_SECRET_ACCESS_KEY -u AWS_SESSION_TOKEN \
  aws sts get-session-token \
  --serial-number "${MFA_ARN}" \
  --token-code "${CODE}" \
  --duration-seconds "${DURATION}" \
  --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken,Expiration]' \
  --output text)

echo "export AWS_ACCESS_KEY_ID='${AK}'"
echo "export AWS_SECRET_ACCESS_KEY='${SK}'"
echo "export AWS_SESSION_TOKEN='${ST}'"

echo "MFA session valid until ${EXP}" >&2
