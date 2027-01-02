# XMG infrastructure deployment

Terraform for Xangobolt Management Group (XMG), run by GitHub Actions. It hosts the XMG website on a private S3 bucket behind CloudFront. The website code lives in [`xangobolt/xmg-web`](https://github.com/xangobolt/xmg-web).

| Path | What it is |
|---|---|
| `infrastructure/xmg/aws/environments/production/website` | Website stack; settings are in `terraform.tfvars` |
| `tf_modules/aws_modules/aws_static_website` | Reusable S3 + CloudFront + domain + deploy role module |
| `tf_modules/aws_modules/aws_form_api` | Receives the website's forms: saves them, emails submissions, alerts on failure |
| `scripts/github-actions-bootstrap.yaml` | One-time AWS setup: state bucket, GitHub OIDC, plan and apply roles |
| `.github/workflows/terraform.yml` | Validate, plan and apply |
| `docs/examples/xmg-web-deploy.yml` | Deploy workflow to copy into `xmg-web` |

## How changes ship

1. Open a pull request. Actions validates it and posts the plan as a comment.
2. Merge to `main`. Actions plans again, then applies through the `production` environment.

AWS access uses short-lived OIDC credentials; there are no stored AWS keys. The plan role cannot change anything. The apply role is limited to the website's services and can only be used from the `production` environment.

## First-time setup

Do this before merging anything to `main`.

**1. Create the AWS side**, signed in to the account that will host XMG:

```bash
aws cloudformation deploy --region us-east-1 --stack-name xmg-github-actions-bootstrap --template-file scripts/github-actions-bootstrap.yaml --capabilities CAPABILITY_NAMED_IAM --profile <profile>
```

If the account already has a GitHub OIDC provider, add `--parameter-overrides CreateOidcProvider=false`.

**2. Create the `production` environment** in this repo's settings. Restrict deployment branches to `main` and add yourself as a required reviewer. Without the branch restriction, any branch in this repo could use the apply role.

**3. Add repository variables** (Settings → Secrets and variables → Actions → Variables) from the CloudFormation stack's outputs: `TF_STATE_BUCKET`, `AWS_PLAN_ROLE_ARN`, `AWS_APPLY_ROLE_ARN`. Until `AWS_PLAN_ROLE_ARN` exists, plan and apply are skipped.

**4. Run the Terraform workflow** on `main` and approve the apply. The site gets a `*.cloudfront.net` address.

**5. Connect `xmg-web`.** Copy `docs/examples/xmg-web-deploy.yml` to `.github/workflows/deploy.yml` there, and set the four variables shown in this stack's `web_repo_variables` output.

## Moving globalxmg.com to Route 53

The domain is registered at Squarespace and stays there; only its DNS moves. It already carries live Google Workspace email and has DNSSEC on, so **the order matters**. Skipping step 2 or 3 can take the whole domain, including email, offline.

1. **Create the zone.** The first apply creates the Route 53 zone with the email records in `email.tf`. Nothing is live yet.
2. **Check the copy.** For one of the servers in the `name_servers` output, each of these must match what the same command returns without `@<name server>`. Any record added at Squarespace since 2026-12-28 needs adding to `email.tf` first.

   ```bash
   for q in "MX globalxmg.com" "TXT globalxmg.com" "TXT google._domainkey.globalxmg.com" "TXT _dmarc.globalxmg.com"; do dig +short $(echo $q) @<name server>; done
   ```

3. **Turn off DNSSEC at Squarespace**, then wait until `dig +short DS globalxmg.com` returns nothing, plus another 24 hours for caches to clear.
4. **Switch name servers** at Squarespace to the four in the `name_servers` output. Wait until `dig +short NS globalxmg.com` shows them, then send and receive a test email.
5. **Turn on the domain.** Set `enable_custom_domain = true` in `terraform.tfvars` and merge. This issues the certificate, adds DNS for the apex and `www`, redirects `www` to the apex, and turns on submission emails.

From step 4 on, change DNS records here, not at Squarespace.

## Website forms

The site posts submissions and newsletter sign-ups to one address, `PUBLIC_FORM_ENDPOINT` in the `web_repo_variables` output.

| Form | Saved in DynamoDB | Emailed to `notify_email` |
|---|---|---|
| Submission | `xmg-web-submissions` | Yes, once `enable_custom_domain` is on. Replying goes to the sender. |
| Newsletter | `xmg-web-subscribers` | No |

- **After the first apply**, click the confirmation link AWS sends to `alert_email`. Until then, failure alerts don't arrive. That inbox must accept mail from outside the organization first: after a bounce, AWS stops sending to it for 7 days.
- **If you get an alert**, check `xmg-web-submissions` in the AWS console. Entries are saved before they're emailed.
- **Emails stay inside XMG**, so Amazon SES can stay in its sandbox. Sending the newsletter needs a separate service, or SES production access.
- **These tables hold personal details.** Don't paste entries into issues or pull requests; this repo is public. To delete someone's data, remove their items from both tables. Backups keep deleted items for up to 35 days.

If the bootstrap stack already exists, run its `deploy` command again before applying changes to the forms, so the pipeline has the permissions it needs.

## Site behaviour

`spa_mode = false` suits a multi-page static site: `/about` serves `/about/index.html`, and missing pages show `/404.html`. Set it to `true` for a client-side-routed app, where every path serves `/index.html`.

## Local use

Needs Terraform 1.10 or newer.

```bash
terraform init -backend-config="bucket=<state bucket>"
```
