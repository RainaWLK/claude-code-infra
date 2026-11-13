## basic architecture
the baseline files:
- main.tf
- outputs.tf
- variables.tf
- provider.tf: backend, provider, and provider related resources

and folder
- configs: tfvars

## basic variables
the basic variable and default value in tfvars are:
- account: 123456789012
- region: ap-northeast-1
- env: dev or env of this tfvars

don't assign default value of these basic variables in variables.tf (terraform variable resource)
It means, if these basic variables missing, terraform operation should be failed to let operator know something error.

## workspaces
### single default workspace
If there is only default workspace exists, this is a single default workspace project
the tfvar file is `terraform.tfvars`
put at same path of tf project

### multiple workspaces
support multiple workspaces, for example: dev, stg, prod
each workspace has itself config file, which naming is:
<env>.main.auto.tfvars

put tfvars in configs/

> the workspace name may not equal with var.env
> for example, we may have workspace dev, stg, prod, forest, the forest is a special project and it is prod env. 

> don't define workspace as variable

## default tag
- Project
- Team
- Environment: var.env


