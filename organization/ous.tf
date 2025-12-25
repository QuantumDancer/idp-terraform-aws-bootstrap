# This creates the follwoing organizational unit structure
#
# Root
# └── Workloads
#     ├── NonProd
#     └── Prod

resource "aws_organizations_organizational_unit" "workloads" {
  name      = "Workloads"
  parent_id = aws_organizations_organization.this.roots[0].id

  tags = {
    Name = "Workloads"
  }
}

resource "aws_organizations_organizational_unit" "workloads_nonprod" {
  name      = "NonProd"
  parent_id = aws_organizations_organizational_unit.workloads.id

  tags = {
    Name        = "NonProd"
    Environment = "non-production"
  }
}

resource "aws_organizations_organizational_unit" "workloads_prod" {
  name      = "Prod"
  parent_id = aws_organizations_organizational_unit.workloads.id

  tags = {
    Name        = "Prod"
    Environment = "production"
  }
}
