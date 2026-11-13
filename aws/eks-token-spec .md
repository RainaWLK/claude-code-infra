## background
By default, the kubeconfig use `aws eks get-token` to get user token.
But it would get token before each time we execute any commands.
The operating time may be faster if we cached token.
```
users:
  - name: arn:aws:eks:us-west-2:1234567890:cluster/eks-dev
    user:
        exec:
            apiVersion: client.authentication.k8s.io/v1beta1
            args:
              - --region
              - us-west-2
              - eks
              - get-token
              - --cluster-name
              - eks-dev
              - --output
              - json
            command: aws
```

## Do
write a scripts to get eks token, this script would be integrated with kubeconfig.

input:
- region
- cluster name
- (optional) aws role name

output:
- see what needs in kubeconfig

the scripts manage tokens by cluster, return valid token.
If token expired or missed, refresh token.

## Implementation
The repo now includes a helper at `aws/eks-token.sh` and a compatibility wrapper at `aws/get-eks-token.sh`.

Usage:
```bash
./aws/eks-token.sh --region us-west-2 --cluster-name eks-dev
./aws/eks-token.sh --region us-west-2 --cluster-name eks-dev --role-arn arn:aws:iam::123456789012:role/EKSAdmin
```

The script caches one token per cluster/region/role in `~/.cache/eks-token-cache` (or `XDG_CACHE_HOME`), reuses it while still valid, and refreshes automatically when it is missing or close to expiry.

Example kubeconfig fragment:
```yaml
users:
  - name: arn:aws:eks:us-west-2:123456789012:cluster/eks-dev
    user:
      exec:
        apiVersion: client.authentication.k8s.io/v1beta1
        command: /path/to/initenv/aws/eks-token.sh
        args:
          - --region
          - us-west-2
          - --cluster-name
          - eks-dev
          - --role-arn
          - arn:aws:iam::123456789012:role/EKSAdmin
```

The output is the ExecCredential JSON expected by Kubernetes:
```json
{
  "kind": "ExecCredential",
  "apiVersion": "client.authentication.k8s.io/v1beta1",
  "status": {
    "expirationTimestamp": "2026-11-13T16:00:00Z",
    "token": "k8s-aws-v1..."
  }
}
```

- use jq to parse json.
- Don't depend on python.
- use aws cli to call AWS API

## DEBUG mode
if DEBUG=true in environment variable
- print time usage (mini seconds) to stdout at the end of scripts.
- print cache hit message.